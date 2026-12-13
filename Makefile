EXTENSION  = pg_lakekeeper
EXTVERSION = 0.1
SCHEMA    := $(shell sed -n "s/^schema = '\(.*\)'/\1/p" $(EXTENSION).control)

# Ordered: the binding and the pin must install before anything that uses them.
SQL_SRC = \
	sql/000_header.sql \
	sql/005_pin.sql \
	sql/010_bind.sql \
	sql/020_meta.sql \
	sql/100_warehouse.sql \
	sql/110_namespace.sql \
	sql/120_tabular.sql \
	sql/130_table.sql \
	sql/140_schema.sql \
	sql/150_view.sql \
	sql/160_generic_table.sql \
	sql/170_identity.sql \
	sql/180_grant.sql \
	sql/190_tag.sql \
	sql/200_fn_schema.sql \
	sql/210_fn_table.sql \
	sql/220_fn_view.sql

# The functions the shared library implements; the standalone script omits them.
SQL_NATIVE = sql/300_native.sql
SQL_END    = sql/900_cleanup.sql

DATA_built  = $(EXTENSION)--$(EXTVERSION).sql
STANDALONE  = $(EXTENSION)-standalone.sql
EXTRA_CLEAN = $(EXTENSION)--$(EXTVERSION).sql $(STANDALONE)

# The shared library, built by cargo against this pg_config's server.
PG_MAJOR     = $(shell $(PG_CONFIG) --version | sed -E 's/^PostgreSQL ([0-9]+).*/\1/')
CARGO        ?= cargo
CARGO_TARGET_DIR ?= target
# Built for one major: cargo writes every build to the same file, so make keeps a
# copy per major.
LIBRARY      = $(CARGO_TARGET_DIR)/release/$(EXTENSION).pg$(PG_MAJOR).so

REGRESS      = 00_meta 01_contract 02_guard 10_warehouse 20_tabular 30_table 40_schema 50_view 60_generic_table 70_identity 80_grant 90_tag A0_schema_json B0_table_metadata C0_view_metadata D0_privileges E0_readme F0_document_parity G0_operations
REGRESS_OPTS = --inputdir=test --outputdir=test --use-existing

PG_CONFIG ?= pg_config
PGXS      := $(shell $(PG_CONFIG) --pgxs)
include $(PGXS)

all: $(LIBRARY)

$(EXTENSION)--$(EXTVERSION).sql: $(SQL_SRC) $(SQL_NATIVE) $(SQL_END)
	cat $^ > $@

# Every file cargo reads, so that `make install` after `make` runs no build.
LIBRARY_SRC = Cargo.toml Cargo.lock .cargo/config.toml $(shell find src upstream/crates -type f)

$(LIBRARY): $(LIBRARY_SRC)
	PGRX_PG_CONFIG_PATH='$(PG_CONFIG)' CARGO_TARGET_DIR='$(CARGO_TARGET_DIR)' \
	  $(CARGO) build --locked --release --no-default-features --features pg$(PG_MAJOR)
	cp '$(CARGO_TARGET_DIR)/release/lib$(EXTENSION).so' '$@'

install: install-library

# A build of the library with Lakekeeper's own database tests compiled in, for
# test/upstream/run.sh. It replaces the installed library.
UPSTREAM_TESTS_DIR = $(CARGO_TARGET_DIR)/upstream-tests

upstream-tests:
	PGRX_PG_CONFIG_PATH='$(PG_CONFIG)' CARGO_TARGET_DIR='$(UPSTREAM_TESTS_DIR)' \
	  RUSTC_WRAPPER='$(CURDIR)/tools/rustc-test-cfg.sh' \
	  $(CARGO) build --locked --release --no-default-features --features pg$(PG_MAJOR),upstream-tests \
	  --config 'build.rustflags=["--cfg", "lakekeeper_spi_test"]'

install-upstream-tests: upstream-tests
	$(MKDIR_P) '$(DESTDIR)$(pkglibdir)'
	$(INSTALL_SHLIB) $(UPSTREAM_TESTS_DIR)/release/lib$(EXTENSION).so '$(DESTDIR)$(pkglibdir)/$(EXTENSION)$(DLSUFFIX)'

install-library: $(LIBRARY)
	$(MKDIR_P) '$(DESTDIR)$(pkglibdir)'
	$(INSTALL_SHLIB) $(LIBRARY) '$(DESTDIR)$(pkglibdir)/$(EXTENSION)$(DLSUFFIX)'

uninstall: uninstall-library

uninstall-library:
	rm -f '$(DESTDIR)$(pkglibdir)/$(EXTENSION)$(DLSUFFIX)'

# A single script for a server where an extension cannot be installed.
standalone: $(STANDALONE)

$(STANDALONE): $(SQL_SRC) $(SQL_END) $(EXTENSION).control
	@test -n '$(SCHEMA)' || { echo "no schema = '...' line in $(EXTENSION).control" >&2; exit 1; }
	{ \
	  echo 'BEGIN;'; \
	  echo 'CREATE SCHEMA IF NOT EXISTS $(SCHEMA);'; \
	  echo 'SET LOCAL check_function_bodies = off;'; \
	  cat $(SQL_SRC) $(SQL_END) | sed -e '/^\\echo/d' -e 's/@extschema@/$(SCHEMA)/g'; \
	  echo 'COMMIT;'; \
	} > $@

repin:
	tools/repin.sh

.PHONY: repin standalone install-library uninstall-library upstream-tests install-upstream-tests
