/*
 * at_commit(sql) runs a query when the calling transaction commits, from
 * XACT_EVENT_PRE_COMMIT, as an extension that commits to the catalog there does.
 * No snapshot is active then, so the callback pushes one.
 */
#include "postgres.h"

#include "access/xact.h"
#include "executor/spi.h"
#include "fmgr.h"
#include "utils/builtins.h"
#include "utils/memutils.h"
#include "utils/snapmgr.h"

PG_MODULE_MAGIC;

static char *query = NULL;

static void
run_at_commit(XactEvent event, void *arg)
{
	char	   *sql = query;

	if (event != XACT_EVENT_PRE_COMMIT && event != XACT_EVENT_ABORT)
		return;
	query = NULL;
	if (event == XACT_EVENT_ABORT || sql == NULL)
		return;
	PushActiveSnapshot(GetTransactionSnapshot());
	SPI_connect();
	SPI_execute(sql, false, 0);
	SPI_finish();
	PopActiveSnapshot();
}

void
_PG_init(void)
{
	RegisterXactCallback(run_at_commit, NULL);
}

PG_FUNCTION_INFO_V1(at_commit);

Datum
at_commit(PG_FUNCTION_ARGS)
{
	query = MemoryContextStrdup(TopMemoryContext, text_to_cstring(PG_GETARG_TEXT_PP(0)));
	PG_RETURN_VOID();
}
