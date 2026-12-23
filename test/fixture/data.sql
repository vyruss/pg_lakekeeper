--
-- PostgreSQL database dump
--

\restrict AyY1gZOvSHNh3DW8oztAfdjp1U9sIKdH4ipRZnWoJR3YntQ9gA4sELOavVsyd9w

-- Dumped from database version 15.19 (Debian 15.19-1.pgdg13+2)
-- Dumped by pg_dump version 15.19 (Debian 15.19-1.pgdg13+2)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: _sqlx_migrations; Type: TABLE DATA; Schema: public; Owner: -
--

SET SESSION AUTHORIZATION DEFAULT;

ALTER TABLE "public"."_sqlx_migrations" DISABLE TRIGGER ALL;

INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (1, 'setup', '2026-12-13 00:10:53.030583+00', true, '\x44748caaec8b09f6fa20eb95f83d8aea7f9d51afdc52bfcafa8c58d44bec7fb1a6fc711b6d7cc0548a9367dd2ac19a81', 8380522);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (2, 'warehouse', '2026-12-13 00:10:53.030583+00', true, '\x58f595584b3b88f1865995e4af0ef84d8908c80d2f77e8a19e02f130d4332292643a70664b9d297d16a7e8505fb3cfa3', 3701863);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (3, 'secret', '2026-12-13 00:10:53.030583+00', true, '\x225a1b4719428159722d577e561d28b65e05f0b25b194ffbf6b60c8a249622538387049a083769171281f6d0ea7b3dcb', 1300477);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (4, 'namespace', '2026-12-13 00:10:53.030583+00', true, '\xcecdbb17a4110070c57062bd62c8dd239bf71fa5610e2f9b471c794d580d7381bf6b7b2ca68e48e139828176efb690c9', 2327056);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (5, 'table', '2026-12-13 00:10:53.030583+00', true, '\x9aef13da32da13ffe98a021198fd0201d5ea7a25f82db1f9ddab765e307988de099005e4f6f26f0bf87ebd35e8b8ca89', 2139061);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240620151429, 'timecolumns', '2026-12-13 00:10:53.030583+00', true, '\x255792dcad31ae41b33215ec2a724a6c758c8b56dd0cdb5916798745f55521c006c907085af498045869f48d42574547', 198014);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240620151514, 'tabular identifiers', '2026-12-13 00:10:53.030583+00', true, '\xd229b1be11187cac021d6e546b4b6f4af59c4504ed8c3f1ddf6bcd96376e66ea8665f9d565a8e2e6c3b4ce7dfa6fb311', 6191145);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240620151544, 'views', '2026-12-13 00:10:53.030583+00', true, '\x070336ffd87183e9e5bd4b1c72b025d71ed504d9d92ab12b33b8031fd5af2cf1a0dd9917e6bb4e625c749e1408dd1e1b', 9468076);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240897111544, 'view versions are i32', '2026-12-13 00:10:53.030583+00', true, '\x84f46223a0c4a900a026d08922ea82c40e0961bc506310b38e3f247ee0b62c0f84daf48fc840ea93dd269b7f201ed128', 7737537);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240898160621, 'tabular deleted at', '2026-12-13 00:10:53.030583+00', true, '\x19152bb9a9069d3e708d6559d816b284db33823f8b6fa52656a80cc0b46009e9830cf3b9b7c9b9087f4c68cffcf6e3d1', 116380);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240898175225, 'tabular deletion extended', '2026-12-13 00:10:53.030583+00', true, '\x96f284a89006b4f8317c7c78e0969b5f81948124d71c17338cd9267954e4ff117a0eecbf99acbdae6d6b46a330db08ad', 761899);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240899175225, 'tabular expiration', '2026-12-13 00:10:53.030583+00', true, '\x19cac9768c9b611a14f459c434cbe02291a8fdbf6585db17f3349db51c6ab17f9771b6487141a2ea70b310cd12590458', 5839352);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240909120857, 'configurable drops', '2026-12-13 00:10:53.030583+00', true, '\xc7b480b4d576d774c6da07b2011225be3e1392d6e80c102722e1f64bbf7d7317c64fc193dd9bdc33e81ae80dba0d1c06', 499334);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20240911094637, 'unique tabular location', '2026-12-13 00:10:53.030583+00', true, '\x5d68135df940e2bf31b496b258df36e31218ce4feacb49ab37cc272603edfb2a5f6d67edfafc34ba6773d75bbfb7878e', 535261);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241006083546, 'projects-table', '2026-12-13 00:10:53.030583+00', true, '\x300a586e0947cf994fb1043af0acddd2eabed168b94b215038e3c9f7668a1328402914abd5e5983cd5b6b25698dfb153', 1785783);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241009122911, 'users and roles', '2026-12-13 00:10:53.030583+00', true, '\x633c0a8822c896e89249d5ada24c39dc1197b132b57d462cc4e59566851fc5dbeb5d064e900f15345de5c221af59a579', 16518915);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241011203612, 'server', '2026-12-13 00:10:53.030583+00', true, '\x4571f34b4f62ecc9f90e413c228d37f59c278b478d3ceefb7ec546b31321df2a8aa020db9b7e5be266481c1ffdb2b577', 1871766);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241106163000, 'user email search', '2026-12-13 00:10:53.030583+00', true, '\x4e98d3e168ffc1c9901351bbc86d085025ede29b96270154cc843749d9c27a7bb1052a8703e0ec345c88523780610e82', 693710);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241106201139, 'split table metadata', '2026-12-13 00:10:53.030583+00', true, '\xc4292b2f4c49baa6c42aabebbee93c9dc64c63b45ecbb791a875b78f48a84980db8b9fcb3b2baf20d26c8870e1ef4e4c', 21299337);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241117144332, 'task queue indexes', '2026-12-13 00:10:53.030583+00', true, '\x93069e237dc85e2d6ec5bf717feb088b71beffa3c74c97003c859e9ded5c5f265e8121970952f907777d6b2744695cdf', 1321506);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241216114355, 'table statistics', '2026-12-13 00:10:53.030583+00', true, '\x8ddc9dbca113fb69dfcf3c5311c3e5b24450b42300eeb2848cceb3f56de3e9e1b9a95953b5f8b5d224937f94477007eb', 4003133);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241216150545, 'fix schemaless snapshots', '2026-12-13 00:10:53.030583+00', true, '\xc06ec31cf310ef63bbed99590b05ee1a4d1df51cf1378bc3291d82261f864c0ae4501896cca3ec35e44cf123e28976da', 123804);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20241224055514, 'unique user email', '2026-12-13 00:10:53.030583+00', true, '\xd5fc3bcb8af5706cea9434a948fc6426f083e6bf31f94389953440d4e7f054994562f6cdedec1ab7df5cc06f892918cf', 562523);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250108131004, 'statistics', '2026-12-13 00:10:53.030583+00', true, '\x87c07858acedf8b9599d1eee6a9bbe23e2430aef4012f673b2d2ff719df3f99cb214252a0307993cb114339eb04a949d', 2714939);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250216105917, 'variant protocols', '2026-12-13 00:10:53.030583+00', true, '\x76c58ded446245c86dd7cac5bddd34ccd9126db5eae307a5942c18875126f5999238569c02076742d63dc3c7a98fa222', 2596455);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250304100842, 'string project ids', '2026-12-13 00:10:53.030583+00', true, '\x42d41bcc48fde8622073cd669b7eeba8396f3b463aec28e4370402ada7f9eefa424cca45f074ca540a7c4dfea46e5d65', 4626250);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250310181331, 'endpoint stats', '2026-12-13 00:10:53.030583+00', true, '\x0e475131b17449d48330d9979e78c69e43d72854e691528a9a7a9a83acf8658142865c552424848089b45239848ee59f', 5495632);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250326153233, 'table statistics fkey', '2026-12-13 00:10:53.030583+00', true, '\xda90a37bee3f857b21e8374f1adefc865b8bf05ce090d06626eb34a135f58159ae598a0afab8bb29aa6a2e16ca440c9b', 1121038);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250328131139, 'fix sequence number', '2026-12-13 00:10:53.030583+00', true, '\xd8a6efb1006b7f9477c511c70591da1c73e6b2e6ada9fa9062524444213faed8cd8dc32ce5db8a7254a4ffc4459532fe', 740319);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250401163352, 'project id constraints', '2026-12-13 00:10:53.030583+00', true, '\xa16230d4226b6a55a644c24239f5fbb40be816d96aa4ecc3b155a41042bd30892ec06996dcb64f3951110419b48e6a53', 1412769);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250407144536, 'fix warehouse deletion fk', '2026-12-13 00:10:53.030583+00', true, '\xdc02cc58d053f9fad616db6705cfff33364fa822e22e29f0f9228feab8835164cd266b7466c72ced1b12eeee3d8fa590', 772870);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250409201248, 'cascade delete', '2026-12-13 00:10:53.030583+00', true, '\x725285449a654945fffa2a2941799acecce7e38d37fe13e32b8ad690b6365760a058ebc2fcdb9ba9d8e2b57892d9e8d9', 977967);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250410024101, 'fix warehouse stats', '2026-12-13 00:10:53.030583+00', true, '\x563ba555ceeade50819aee877fd130d1c5b7cf8286b571ba8fc28f01d3a97c73de60a2027c62dd6abfc00fec1d3b49bb', 3872465);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250412220607, 'restructure endpoints', '2026-12-13 00:10:53.030583+00', true, '\xa82ad2ccbb7eaa4e3bcac1c246ce901ab97e12951345d3b55699e6428b3560f2103bde8899694a7ea0d80fbf2a43c7c8', 6513063);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250428072447, 'add task warehouse id idx', '2026-12-13 00:10:53.030583+00', true, '\x456a06466a8f75dd5db3779c046ae55dfb3c4f9ce3d5b72bce99aa4a77ce4bf85545fcd0390b0e3f8c5106185b95ea28', 2267433);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250505101407, 'fix index function', '2026-12-13 00:10:53.030583+00', true, '\x2b2885dbc012ecaac71fc2e3a2c67399c5d30139f8176e613c574dd834e07a7010f5cfdaf7206e3f0ac48fef7e795593', 109868);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250506094141, 'fix index function2', '2026-12-13 00:10:53.030583+00', true, '\x41d5623f06bcd747458a96bef6d49edd8f21820d484f95e97298032bb143dc671cc5f8c6defc7305727525b25830b302', 54313);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250513172324, 's3 sign table endpoint', '2026-12-13 00:10:53.030583+00', true, '\x14c7c0c6f8698b881fb1b7886c8e77c9aafb1e2a0b5c83f92b676cee98267f444448d0fcad4a6616cebfb55b2bb84891', 83468);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250523101407, 'tasks store their state', '2026-12-13 00:10:53.030583+00', true, '\xd683513c18f6c69d5554f5b6668440a0f0f986cace59c1b5be5c81be9c72c65db2190f22554348b1b51a949a6f841309', 11667000);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250623114333, 'fix soft deleted tabulars', '2026-12-13 00:10:53.030583+00', true, '\x69c17d9fa0097f5fdae0038bba6456928b019b013fa1fa2e59f94557f200b02d5c7e93c48c32f158a21212a8a2594bfd', 1950555);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250826171037, 'task runtime information', '2026-12-13 00:10:53.030583+00', true, '\xe94445d3c02c310458359196019123c8ca5f1e060139730b3e914b26d1b51cbf0011a1feff343929af3ba1cff4c7b6c2', 6826987);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250904142650, 'reusable table id', '2026-12-13 00:10:53.030583+00', true, '\xa514abf508d7e9183c5bc293656010c2cf1e42e05f0caba5fa3e2a2f2dd43d8f5aae151a13eea886459720faa4dd95fc', 27566155);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250919101934, 'add task entity name', '2026-12-13 00:10:53.030583+00', true, '\x5f1014aa1080bb434de90cb511101d77cf471b210afe9bbaf9f197d50da51f439a5d60fec317c0546d6e4ade0bf7ebc9', 3753160);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250923102542, 'v3 support', '2026-12-13 00:10:53.030583+00', true, '\x3a79587d573174c1286da46ad4644b97badcefe80556fe4c50cb2e84d57d7435783b62f671dcab7a8bd4a70c4884f64d', 2818354);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250923164029, 'fuzzy tabular search', '2026-12-13 00:10:53.030583+00', true, '\x103bb5d0f13ea02d35b70ae495d8964412251c90dbea7ddd1ed3d1caea692dd22a7a539cedf076ca73d6cf59a2657452', 18125231);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20250930101627, 'active tabulars remove namespace join', '2026-12-13 00:10:53.030583+00', true, '\x593c731cd893b3fd8ef983a4f75009528808d810593f2727f52ca10a344a0d1e8174d7a9e88881f79417f5666dc28a59', 488553);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20251003103404, 'fix project endpoint stats', '2026-12-13 00:10:53.030583+00', true, '\x569ccc3f2c9d7bb50ec89fdc888769a65ca3236f89b01b896f13867b4bddfcdb262b9002cede9e93f2bf5cd4e54600bf', 280840);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20251027163724, 'introduce entity versions', '2026-12-13 00:10:53.030583+00', true, '\xfc4c004bb9ec2f641bd3d4dfab45cbf5baaeeeb2bb0175c14cd53ee4ea50aec503d9a228788530ff483533d8b0576323', 1037320);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20251109122721, 'role project filter', '2026-12-13 00:10:53.030583+00', true, '\x606b2b212b19609b678003d25557fe62ad58bf1d1aeecbcac18419a7982749c12f98603d917c2a459473dfb7ad4d80e2', 1136668);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20251117114624, 'action endpoint statistics', '2026-12-13 00:10:53.030583+00', true, '\x9d543932d02cac35ce815e8cd6701e95843bd15b3d79ad94098a1dcb2ba02e0909ec48b76055c020ac7b0da7139ed45b', 856418);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20251121072340, 'role external id', '2026-12-13 00:10:53.030583+00', true, '\x3a3ff71ca594036dfabb1afc0050dfa252c664b4407c59659812d238ae46f5156e0da5acb888f9e9fddbd9e5576e2ed0', 736801);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20251228101923, 'enable tasks on project level', '2026-12-13 00:10:53.030583+00', true, '\x4b37aefd7ee8a615b002440ac5ab0c24ad02972d6e591f762281edee819618ef00aac0b419aa6f34fe2933ca22d81a37', 12273396);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260219081950, 'improve list performance', '2026-12-13 00:10:53.030583+00', true, '\xe274713de4ad41421623946f543cd00aeea5e2e34fdee15755130ececf4bde79dd6661e5dcb888bc1435558d3bbf733c', 4959048);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260220011106, 'string role id', '2026-12-13 00:10:53.030583+00', true, '\xec8049a0a96bae04831452df46f3d3998db0e786b2f50b8dcb28d2e9cdb52da42121a79f2c76e3ba03ebe53c015923bf', 1565417);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260301083426, 'user role mappings', '2026-12-13 00:10:53.030583+00', true, '\xb4793d54e8352013c49bcc67f529dec265f0ca73e8480fa36ead31402de6de6658e186b6e558612f1ed184c29c195b90', 4100837);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260318120000, 'idempotency record', '2026-12-13 00:10:53.030583+00', true, '\xfbd914a0cb067ade744d4f3461a668c8c22253df4958759aab7833440369c2a0faed7d7f80ce57a6cf1080d817261564', 1683791);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260513091606, 'drop unique user email', '2026-12-13 00:10:53.030583+00', true, '\xda8f014576ee46e50bc33d914b4659fe02591b2d72084c33722ac0b0ae2ecb6b59acd1d3b4746c3637e197a02ca88b67', 114316);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260525120000, 'fix namespace trigger wholerow when', '2026-12-13 00:10:53.030583+00', true, '\x29be3c0d646d1aff68f5c5efb8a1463e4a27d11b666e3c13affd430665e53b68aa7570ec7d2df354a0cd70d2b0b65a4c', 250022);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260527120000, 'add schedule task endpoint', '2026-12-13 00:10:53.030583+00', true, '\xa046d7c4047684771dd416596e100d0f6eee2731fa0a4266957f98dbf9eea6c1ca595a75ca0c078bfa61bd7c84e95b0d', 111852);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260529000000, 'add generic table', '2026-12-13 00:10:53.030583+00', true, '\x519eb57638de32a80737b143ea5cb22b6417ebd17abc2896fb9b13d7b68439096b0a48c18be6b5caced1dc55cb71a8fe', 16485532);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260529120000, 'warehouse format version policy', '2026-12-13 00:10:53.030583+00', true, '\x46fb8da91a336e1f3d8560bfae3b9824cc0ed2db516a2eccbf916b20ffa555700082b9ff7d1b3bfe7ff294b6ec154d0f', 608279);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260601000000, 'role membership', '2026-12-13 00:10:53.030583+00', true, '\x7c2f6323b7f8ef844a2b91b3f7bfd5caa89ddd54a1f72ace7f16a616134cf78731b3246a69058660ddf34ce9cf5d14f1', 1460249);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260605000000, 'warehouse managed by', '2026-12-13 00:10:53.030583+00', true, '\x7d09b329832755e7e36a2f83f4c36a8f89e3be1f4ff404048eb3714d48b66dadfffeda6b31a63d16ec77cf1b421b46a6', 314764);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260607000000, 'role membership endpoints and user name nullable', '2026-12-13 00:10:53.030583+00', true, '\x70f8ac73b2de457e8632f5a14d14072930abc01055c0033413862d3587f7f76978f6e6e0c077069e2e8c0c21f2bce1ed', 1366321);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260625000000, 'normalized schema', '2026-12-13 00:10:53.030583+00', true, '\x9bc3e8e236d24341c7eedccb8bd9c1db43799ebbb0af38619352ef27ecf78e81861d08fe92c300c5d12b6c4fb82f1887', 3388361);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260720000000, 'tags', '2026-12-13 00:10:53.030583+00', true, '\x42d3e2bbc08fb9d280ff33c189166aec552df008c03e394acc48b57af3ac2d76e9f11a9b6ea78e56db873016d8adc05d', 9569437);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260806220000, 'add warehouse validate endpoints', '2026-12-13 00:10:53.030583+00', true, '\xb4e371ba6bd76966341081177d8339fb35955a2af30bc5ce9136c25296084ed8f714de0a474fd0fd488ebbfc19df62b4', 355331);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260811000000, 'grants', '2026-12-13 00:10:53.030583+00', true, '\x8b1e897da492fd4691706ac3e60dabafaaa9989aeab480949872b574380ab6bc5c2da6c82e095d7c1c5dec045c7bf565', 9780296);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260812090000, 'add move namespace endpoint', '2026-12-13 00:10:53.030583+00', true, '\x766efaa7abe4dc1ef7e6fb2ad999eae2825d4149157d0fcca6e2c242bb95db62e663ffdd9cb6d129e9b1ad7b45bc99ff', 129444);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260813000000, 'fix list tabulars index', '2026-12-13 00:10:53.030583+00', true, '\x2fcb76367038f8bd09f8f18cb9ef41180235ae37c0048d43ad8ce81c94baea906a9a177e4816c3a40c3933a9e17eebff', 757591);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260814090000, 'sign by table name endpoint', '2026-12-13 00:10:53.030583+00', true, '\xb6c5d69e27d73bf2e6e6071ba71ee285e140c1b13424e41dc19a080f6f37007a056bea0ea7f30f778317a3d8086cbe9c', 110780);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260829000000, 'subtree grants', '2026-12-13 00:10:53.030583+00', true, '\xf3e82af6deeb69d7a9d81bcedea6c5844d2978c12e36802faca770ea60f041014c280ae8ab40f1b62d85144b1320a7f7', 889149);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20260830000000, 'normalize and index tabular location', '2026-12-13 00:10:53.030583+00', true, '\x4686281ba5646c5e42aded6337c592aa6cdc435fbe0d68419ee81901c2c6abdb493fa54dcc7fc724c03e09e14147f543', 896072);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20261005000000, 'server grants users only', '2026-12-13 00:10:53.030583+00', true, '\xc5414310e3517a329db06f0d39bfd75b77c1e2cc87d79167243a9e7980015626d1b6fc0a869491e743ac84b6176d4789', 513250);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20261015120000, 'endpoint names as text and task schedules', '2026-12-13 00:10:53.030583+00', true, '\x3afac14cf8ed5a6fe5900a1b2d29ee923651d98dc1d20d0ffa5aef6ef3614f058b54b40223be9c39909d9c187f3bfe81', 14132578);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20261021120000, 'cache change log', '2026-12-13 00:10:53.030583+00', true, '\xb0a8a5351eb92bb442dc63d6bd3e41a59f18d203b0230e86961f8ed8b46c05bc9147a76d87a07e7b578509cffc61c88b', 2139802);
INSERT INTO "public"."_sqlx_migrations" ("version", "description", "installed_on", "success", "checksum", "execution_time") VALUES (20261105120000, 'table snapshot table fkey', '2026-12-13 00:10:53.030583+00', true, '\x747b8620fdce3be561ab72d3fa666028946aa4e6787eeebc46a2ea3198de771f706d1fb672068b6dc12203540fd85f42', 538507);


ALTER TABLE "public"."_sqlx_migrations" ENABLE TRIGGER ALL;

--
-- Data for Name: cache_change_log; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."cache_change_log" DISABLE TRIGGER ALL;

INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (1, '725', 'warehouse', '{}', '2026-12-13 00:10:53.33898+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (2, '725', 'namespace', '{}', '2026-12-13 00:10:53.339079+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (3, '725', 'role', '{}', '2026-12-13 00:10:53.339083+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (4, '725', 'user_assignments', '{}', '2026-12-13 00:10:53.339085+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (5, '725', 'role_ancestors', '{}', '2026-12-13 00:10:53.339087+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (6, '725', 'secret', '{}', '2026-12-13 00:10:53.339088+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (7, '735', 'user_assignments', '{oidc~alice}', '2026-12-13 00:10:56.242923+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (8, '735', 'role_ancestors', '{}', '2026-12-13 00:10:56.242999+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (9, '736', 'user_assignments', '{kubernetes~pipeline}', '2026-12-13 00:10:56.255187+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (10, '739', 'warehouse', '{01a26cbd-0395-75bf-921d-93c78fc3e1b4}', '2026-12-13 00:10:56.308106+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (11, '741', 'warehouse', '{01a26cbd-03c0-75e2-9735-b809bf655a4a}', '2026-12-13 00:10:56.342793+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (12, '743', 'warehouse', '{01a26cbd-03e3-7431-af79-1a2079388704}', '2026-12-13 00:10:56.376967+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (13, '744', 'warehouse', '{01a26cbd-03e3-7431-af79-1a2079388704}', '2026-12-13 00:10:56.395365+00');
INSERT INTO "public"."cache_change_log" ("id", "xid", "domain", "keys", "changed_at") OVERRIDING SYSTEM VALUE VALUES (14, '745', 'warehouse', '{01a26cbd-03c0-75e2-9735-b809bf655a4a}', '2026-12-13 00:10:56.412941+00');


ALTER TABLE "public"."cache_change_log" ENABLE TRIGGER ALL;

--
-- Data for Name: project; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."project" DISABLE TRIGGER ALL;

INSERT INTO "public"."project" ("project_name", "created_at", "updated_at", "project_id", "version") VALUES ('Default Project', '2026-12-13 00:10:56.16477+00', NULL, '00000000-0000-0000-0000-000000000000', 0);
INSERT INTO "public"."project" ("project_name", "created_at", "updated_at", "project_id", "version") VALUES ('finance', '2026-12-13 00:10:56.263744+00', NULL, '01a26cbd-0387-77f7-83cf-502960bb3c48', 0);


ALTER TABLE "public"."project" ENABLE TRIGGER ALL;

--
-- Data for Name: warehouse; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."warehouse" DISABLE TRIGGER ALL;

INSERT INTO "public"."warehouse" ("warehouse_id", "warehouse_name", "storage_profile", "storage_secret_id", "created_at", "updated_at", "status", "tabular_expiration_seconds", "tabular_delete_mode", "project_id", "protected", "version", "allowed_format_versions", "default_format_version", "managed_by") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', 'wh_hard', '{"type": "s3", "bucket": "warehouse", "flavor": "s3-compat", "region": "local-01", "endpoint": "http://minio:9000/", "key-prefix": "hard", "sts-enabled": true, "sts-endpoint": null, "sts-role-arn": null, "storage-layout": null, "assume-role-arn": null, "aws-kms-key-arn": null, "sts-session-tags": {}, "path-style-access": true, "legacy-md5-behavior": null, "allow-object-tagging": null, "remote-signing-enabled": true, "push-s3-delete-disabled": true, "remote-signing-url-style": "auto", "sts-token-validity-seconds": 3600, "allow-alternative-protocols": null, "sts-session-policy-principal": null}', 'aae11676-f689-11f1-86cd-73eb53817288', '2026-12-13 00:10:56.301725+00', NULL, 'active', NULL, 'hard', '00000000-0000-0000-0000-000000000000', false, 0, '{1,2,3}', NULL, 'self-managed');
INSERT INTO "public"."warehouse" ("warehouse_id", "warehouse_name", "storage_profile", "storage_secret_id", "created_at", "updated_at", "status", "tabular_expiration_seconds", "tabular_delete_mode", "project_id", "protected", "version", "allowed_format_versions", "default_format_version", "managed_by") VALUES ('01a26cbd-03e3-7431-af79-1a2079388704', 'wh_off', '{"type": "s3", "bucket": "warehouse", "flavor": "s3-compat", "region": "local-01", "endpoint": "http://minio:9000/", "key-prefix": "off", "sts-enabled": true, "sts-endpoint": null, "sts-role-arn": null, "storage-layout": null, "assume-role-arn": null, "aws-kms-key-arn": null, "sts-session-tags": {}, "path-style-access": true, "legacy-md5-behavior": null, "allow-object-tagging": null, "remote-signing-enabled": true, "push-s3-delete-disabled": true, "remote-signing-url-style": "auto", "sts-token-validity-seconds": 3600, "allow-alternative-protocols": null, "sts-session-policy-principal": null}', 'aaeacdb0-f689-11f1-86cd-9383837ec401', '2026-12-13 00:10:56.366117+00', '2026-12-13 00:10:56.389508+00', 'inactive', NULL, 'hard', '00000000-0000-0000-0000-000000000000', false, 1, '{1,2,3}', NULL, 'self-managed');
INSERT INTO "public"."warehouse" ("warehouse_id", "warehouse_name", "storage_profile", "storage_secret_id", "created_at", "updated_at", "status", "tabular_expiration_seconds", "tabular_delete_mode", "project_id", "protected", "version", "allowed_format_versions", "default_format_version", "managed_by") VALUES ('01a26cbd-03c0-75e2-9735-b809bf655a4a', 'wh_soft', '{"type": "s3", "bucket": "warehouse", "flavor": "s3-compat", "region": "local-01", "endpoint": "http://minio:9000/", "key-prefix": "soft", "sts-enabled": true, "sts-endpoint": null, "sts-role-arn": null, "storage-layout": null, "assume-role-arn": null, "aws-kms-key-arn": null, "sts-session-tags": {}, "path-style-access": true, "legacy-md5-behavior": null, "allow-object-tagging": null, "remote-signing-enabled": true, "push-s3-delete-disabled": true, "remote-signing-url-style": "auto", "sts-token-validity-seconds": 3600, "allow-alternative-protocols": null, "sts-session-policy-principal": null}', 'aae5ccca-f689-11f1-89e1-73fad0316f7a', '2026-12-13 00:10:56.332736+00', '2026-12-13 00:10:56.404937+00', 'active', 86400, 'soft', '00000000-0000-0000-0000-000000000000', true, 1, '{1,2,3}', NULL, 'self-managed');


ALTER TABLE "public"."warehouse" ENABLE TRIGGER ALL;

--
-- Data for Name: namespace; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."namespace" DISABLE TRIGGER ALL;

INSERT INTO "public"."namespace" ("namespace_id", "warehouse_id", "namespace_name", "namespace_properties", "created_at", "updated_at", "protected", "version") VALUES ('01a26cbd-0426-730e-a05d-fc7288b63341', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales}', '{"owner": "analytics", "location": "s3://warehouse/hard"}', '2026-12-13 00:10:56.422269+00', NULL, false, 0);
INSERT INTO "public"."namespace" ("namespace_id", "warehouse_id", "namespace_name", "namespace_properties", "created_at", "updated_at", "protected", "version") VALUES ('01a26cbd-0430-7310-ac0f-367a64ea20cd', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu}', '{"location": "s3://warehouse/hard"}', '2026-12-13 00:10:56.432613+00', NULL, false, 0);
INSERT INTO "public"."namespace" ("namespace_id", "warehouse_id", "namespace_name", "namespace_properties", "created_at", "updated_at", "protected", "version") VALUES ('01a26cbd-043e-7083-8bee-9e466bd148a4', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu,q1}', '{"location": "s3://warehouse/hard", "retention": "5y"}', '2026-12-13 00:10:56.446268+00', NULL, false, 0);
INSERT INTO "public"."namespace" ("namespace_id", "warehouse_id", "namespace_name", "namespace_properties", "created_at", "updated_at", "protected", "version") VALUES ('01a26cbd-0447-75a0-bef5-8ce78f896587', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{logs}', '{"location": "s3://warehouse/hard"}', '2026-12-13 00:10:56.455161+00', NULL, false, 0);
INSERT INTO "public"."namespace" ("namespace_id", "warehouse_id", "namespace_name", "namespace_properties", "created_at", "updated_at", "protected", "version") VALUES ('01a26cbd-044f-75f8-8038-85b6b57bfb26', '01a26cbd-03c0-75e2-9735-b809bf655a4a', '{staging}', '{"location": "s3://warehouse/soft"}', '2026-12-13 00:10:56.463412+00', NULL, false, 0);


ALTER TABLE "public"."namespace" ENABLE TRIGGER ALL;

--
-- Data for Name: tabular; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."tabular" DISABLE TRIGGER ALL;

INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', '01a26cbd-0430-7310-ac0f-367a64ea20cd', 'orders', 'table', 's3://warehouse/hard/01a26cbd-045b-706f-8e6c-4133ea1a3d9e/metadata/00002-01a26cbd-04bc-77c6-9a69-716385d751ee.gz.metadata.json', '2026-12-13 00:10:56.475543+00', '2026-12-13 00:10:56.575869+00', NULL, 's3', 'warehouse/hard/01a26cbd-045b-706f-8e6c-4133ea1a3d9e', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-04cb-7093-9ab3-8010d708db70', '01a26cbd-0447-75a0-bef5-8ce78f896587', 'events', 'table', 's3://warehouse/hard/01a26cbd-04cb-7093-9ab3-8010d708db70/metadata/00000-01a26cbd-04cc-7667-ba53-d5ce4e289aaf.gz.metadata.json', '2026-12-13 00:10:56.588445+00', NULL, NULL, 's3', 'warehouse/hard/01a26cbd-04cb-7093-9ab3-8010d708db70', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{logs}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-04e0-70c6-92bc-9c614b32f653', '01a26cbd-0430-7310-ac0f-367a64ea20cd', 'orders_v3', 'table', 's3://warehouse/hard/01a26cbd-04e0-70c6-92bc-9c614b32f653/metadata/00001-01a26cbd-051b-75e3-9762-d610e4979340.gz.metadata.json', '2026-12-13 00:10:56.609005+00', '2026-12-13 00:10:56.67004+00', NULL, 's3', 'warehouse/hard/01a26cbd-04e0-70c6-92bc-9c614b32f653', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-0529-7143-af86-af3470071414', '01a26cbd-0447-75a0-bef5-8ce78f896587', 'encrypted_v3', 'table', 's3://warehouse/hard/01a26cbd-0529-7143-af86-af3470071414/metadata/00001-01a26cbd-0557-71e2-a943-80e897ef258a.gz.metadata.json', '2026-12-13 00:10:56.681649+00', '2026-12-13 00:10:56.730091+00', NULL, 's3', 'warehouse/hard/01a26cbd-0529-7143-af86-af3470071414', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{logs}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-0565-747a-bf01-35506934daaa', '01a26cbd-0447-75a0-bef5-8ce78f896587', 'legacy_v1', 'table', 's3://warehouse/hard/01a26cbd-0565-747a-bf01-35506934daaa/metadata/00000-01a26cbd-0566-704e-908d-ce67f2861d93.gz.metadata.json', '2026-12-13 00:10:56.742285+00', NULL, NULL, 's3', 'warehouse/hard/01a26cbd-0565-747a-bf01-35506934daaa', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{logs}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-057c-7444-a69c-e57ad21d73e0', '01a26cbd-0447-75a0-bef5-8ce78f896587', 'audit', 'table', 's3://warehouse/hard/01a26cbd-057c-7444-a69c-e57ad21d73e0/metadata/00000-01a26cbd-057c-7444-a69c-e57bf8e5f584.gz.metadata.json', '2026-12-13 00:10:56.764474+00', '2026-12-13 00:10:56.803631+00', NULL, 's3', 'warehouse/hard/01a26cbd-057c-7444-a69c-e57ad21d73e0', true, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{logs}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-05d1-75ea-b610-cc6e01da18d3', '01a26cbd-044f-75f8-8038-85b6b57bfb26', 'retired', 'table', 's3://warehouse/soft/01a26cbd-05d1-75ea-b610-cc6e01da18d3/metadata/00000-01a26cbd-05d1-75ea-b610-cc6f8c58bde6.gz.metadata.json', '2026-12-13 00:10:56.849782+00', '2026-12-13 00:10:56.867646+00', '2026-12-13 00:10:56.869793+00', 's3', 'warehouse/soft/01a26cbd-05d1-75ea-b610-cc6e01da18d3', false, '01a26cbd-03c0-75e2-9735-b809bf655a4a', '{staging}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', '01a26cbd-0430-7310-ac0f-367a64ea20cd', 'evolved', 'table', 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00008-01a26cbd-06a3-7594-a2c5-3d9af5cbafa6.gz.metadata.json', '2026-12-13 00:10:56.88008+00', '2026-12-13 00:10:57.062053+00', NULL, 's3', 'warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', '01a26cbd-0430-7310-ac0f-367a64ea20cd', 'eu_orders', 'view', 's3://warehouse/hard/01a26cbd-06af-75b4-a464-fb9e0c78314a/metadata/00001-01a26cbd-06c6-7779-8aba-4b2bce0fc621.gz.metadata.json', '2026-12-13 00:10:57.072042+00', '2026-12-13 00:10:57.09204+00', NULL, 's3', 'warehouse/hard/01a26cbd-06af-75b4-a464-fb9e0c78314a', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-06d5-77a9-b34e-bbad906c28c5', '01a26cbd-0430-7310-ac0f-367a64ea20cd', 'eu_orders_cat', 'view', 's3://warehouse/hard/01a26cbd-06d5-77a9-b34e-bbad906c28c5/metadata/00000-01a26cbd-06d5-77a9-b34e-bbad906c28c5.gz.metadata.json', '2026-12-13 00:10:57.109112+00', NULL, NULL, 's3', 'warehouse/hard/01a26cbd-06d5-77a9-b34e-bbad906c28c5', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{sales,eu}');
INSERT INTO "public"."tabular" ("tabular_id", "namespace_id", "name", "typ", "metadata_location", "created_at", "updated_at", "deleted_at", "fs_protocol", "fs_location", "protected", "warehouse_id", "tabular_namespace_name") VALUES ('01a26cbd-06e4-771d-8034-b4defb4c50a2', '01a26cbd-0447-75a0-bef5-8ce78f896587', 'delta_events', 'generic-table', NULL, '2026-12-13 00:10:57.126687+00', NULL, NULL, 's3', 'warehouse/hard/logs/delta_events', false, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '{logs}');


ALTER TABLE "public"."tabular" ENABLE TRIGGER ALL;

--
-- Data for Name: view; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."view" DISABLE TRIGGER ALL;

INSERT INTO "public"."view" ("view_id", "view_format_version", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 'v1', '2026-12-13 00:10:57.072042+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view" ("view_id", "view_format_version", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06d5-77a9-b34e-bbad906c28c5', 'v1', '2026-12-13 00:10:57.109112+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."view" ENABLE TRIGGER ALL;

--
-- Data for Name: view_schema; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."view_schema" DISABLE TRIGGER ALL;

INSERT INTO "public"."view_schema" ("schema_id", "view_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-06af-75b4-a464-fb9e0c78314a', NULL, '2026-12-13 00:10:57.072042+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_schema" ("schema_id", "view_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-06af-75b4-a464-fb9e0c78314a', NULL, '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_schema" ("schema_id", "view_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-06d5-77a9-b34e-bbad906c28c5', NULL, '2026-12-13 00:10:57.109112+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."view_schema" ENABLE TRIGGER ALL;

--
-- Data for Name: view_version; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."view_version" DISABLE TRIGGER ALL;

INSERT INTO "public"."view_version" ("view_id", "version_id", "schema_id", "timestamp", "default_namespace_id", "default_catalog", "summary", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 2, 1, '2026-12-13 00:10:56+00', '01a26cbd-0430-7310-ac0f-367a64ea20cd', NULL, '{"engine-name": "fixture"}', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_version" ("view_id", "version_id", "schema_id", "timestamp", "default_namespace_id", "default_catalog", "summary", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 1, 0, '2026-12-13 00:10:57.071+00', '01a26cbd-0430-7310-ac0f-367a64ea20cd', NULL, '{"engine-name": "fixture"}', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_version" ("view_id", "version_id", "schema_id", "timestamp", "default_namespace_id", "default_catalog", "summary", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06d5-77a9-b34e-bbad906c28c5', 1, 0, '2026-12-13 00:10:57.109+00', '01a26cbd-0430-7310-ac0f-367a64ea20cd', 'prod', '{"engine-name": "fixture"}', '2026-12-13 00:10:57.109112+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."view_version" ENABLE TRIGGER ALL;

--
-- Data for Name: current_view_metadata_version; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."current_view_metadata_version" DISABLE TRIGGER ALL;

INSERT INTO "public"."current_view_metadata_version" ("view_id", "version_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 2, '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."current_view_metadata_version" ("view_id", "version_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06d5-77a9-b34e-bbad906c28c5', 1, '2026-12-13 00:10:57.109112+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."current_view_metadata_version" ENABLE TRIGGER ALL;

--
-- Data for Name: endpoint_statistics; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."endpoint_statistics" DISABLE TRIGGER ALL;



ALTER TABLE "public"."endpoint_statistics" ENABLE TRIGGER ALL;

--
-- Data for Name: generic_table; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."generic_table" DISABLE TRIGGER ALL;

INSERT INTO "public"."generic_table" ("warehouse_id", "generic_table_id", "format", "doc", "schema_info", "statistics", "version", "created_at", "updated_at") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06e4-771d-8034-b4defb4c50a2', 'delta', 'Delta table registered alongside the Iceberg tables', '{"columns": [{"name": "event_id", "type": "string"}]}', NULL, 0, '2026-12-13 00:10:57.126687+00', NULL);


ALTER TABLE "public"."generic_table" ENABLE TRIGGER ALL;

--
-- Data for Name: generic_table_properties; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."generic_table_properties" DISABLE TRIGGER ALL;

INSERT INTO "public"."generic_table_properties" ("warehouse_id", "generic_table_id", "key", "value", "created_at", "updated_at") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06e4-771d-8034-b4defb4c50a2', 'owner', 'platform', '2026-12-13 00:10:57.126687+00', NULL);


ALTER TABLE "public"."generic_table_properties" ENABLE TRIGGER ALL;

--
-- Data for Name: role; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."role" DISABLE TRIGGER ALL;

INSERT INTO "public"."role" ("id", "name", "description", "created_at", "updated_at", "project_id", "source_id", "provider_id", "version") VALUES ('01a26cbd-0347-7361-85fb-1e6fd707f54b', 'analysts', 'Reads the sales warehouse', '2026-12-13 00:10:56.199588+00', NULL, '00000000-0000-0000-0000-000000000000', '01a26cbd-0347-7361-85fb-1e6fd707f54b', 'lakekeeper', 0);
INSERT INTO "public"."role" ("id", "name", "description", "created_at", "updated_at", "project_id", "source_id", "provider_id", "version") VALUES ('01a26cbd-0354-700c-b55b-4d0fd641c5bc', 'juniors', NULL, '2026-12-13 00:10:56.212973+00', NULL, '00000000-0000-0000-0000-000000000000', '01a26cbd-0354-700c-b55b-4d0fd641c5bc', 'lakekeeper', 0);
INSERT INTO "public"."role" ("id", "name", "description", "created_at", "updated_at", "project_id", "source_id", "provider_id", "version") VALUES ('01a26cbd-0361-70e5-9c26-ce7a0a4a18d8', 'robots', NULL, '2026-12-13 00:10:56.225605+00', NULL, '00000000-0000-0000-0000-000000000000', 'group-robots', 'oidc', 0);


ALTER TABLE "public"."role" ENABLE TRIGGER ALL;

--
-- Data for Name: tag_definition; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."tag_definition" DISABLE TRIGGER ALL;

INSERT INTO "public"."tag_definition" ("tag_definition_id", "project_id", "name", "description", "scope", "value_kind", "created_at", "updated_at") VALUES ('01a26cbd-06f1-772a-9e7a-47a57e74b269', '00000000-0000-0000-0000-000000000000', 'pii', 'Carries personally identifiable information', '{warehouse,namespace,table,view,generic-table,column}', 'marker', '2026-12-13 00:10:57.137635+00', NULL);
INSERT INTO "public"."tag_definition" ("tag_definition_id", "project_id", "name", "description", "scope", "value_kind", "created_at", "updated_at") VALUES ('01a26cbd-06fc-763a-acdd-eccab6e26714', '00000000-0000-0000-0000-000000000000', 'owner', NULL, '{warehouse,namespace,table,view,generic-table,column}', 'free_text', '2026-12-13 00:10:57.14854+00', NULL);
INSERT INTO "public"."tag_definition" ("tag_definition_id", "project_id", "name", "description", "scope", "value_kind", "created_at", "updated_at") VALUES ('01a26cbd-0704-726b-97c6-918cdabf3c2d', '00000000-0000-0000-0000-000000000000', 'tier', NULL, '{warehouse,namespace,table,view,generic-table,column}', 'enumerated', '2026-12-13 00:10:57.156793+00', NULL);


ALTER TABLE "public"."tag_definition" ENABLE TRIGGER ALL;

--
-- Data for Name: users; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."users" DISABLE TRIGGER ALL;

INSERT INTO "public"."users" ("id", "name", "email", "user_type", "last_updated_with", "deleted_at", "created_at", "updated_at") VALUES ('oidc~alice', 'Alice Analyst', 'alice@example.invalid', 'human', 'create-endpoint', NULL, '2026-12-13 00:10:56.176722+00', NULL);
INSERT INTO "public"."users" ("id", "name", "email", "user_type", "last_updated_with", "deleted_at", "created_at", "updated_at") VALUES ('kubernetes~pipeline', 'Nightly Pipeline', NULL, 'application', 'create-endpoint', NULL, '2026-12-13 00:10:56.188668+00', NULL);


ALTER TABLE "public"."users" ENABLE TRIGGER ALL;

--
-- Data for Name: grant_assignment; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."grant_assignment" DISABLE TRIGGER ALL;

INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab7672de-f689-11f1-8b65-d3ef114c4e93', 'user', 'oidc~alice', NULL, 'list_users', 'server', NULL, NULL, NULL, NULL, NULL, '2026-12-13 00:10:57.278875+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab781b52-f689-11f1-86cd-b32cbfa9497e', 'role', NULL, '01a26cbd-0347-7361-85fb-1e6fd707f54b', 'create_warehouse', 'project', '00000000-0000-0000-0000-000000000000', NULL, NULL, NULL, NULL, '2026-12-13 00:10:57.290383+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab79c600-f689-11f1-8922-9f028ae3440b', 'role', NULL, '01a26cbd-0347-7361-85fb-1e6fd707f54b', 'use', 'warehouse', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, NULL, NULL, '2026-12-13 00:10:57.301427+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab7b9e62-f689-11f1-89e1-0fd35412d844', 'user', 'oidc~alice', NULL, 'get_metadata', 'namespace', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0430-7310-ac0f-367a64ea20cd', NULL, NULL, '2026-12-13 00:10:57.313472+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab7d587e-f689-11f1-8249-07c58d94cfcf', 'user', 'oidc~alice', NULL, 'read_data', 'tabular', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', NULL, '2026-12-13 00:10:57.324597+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab7ee63a-f689-11f1-8b65-6f9ec0b37e22', 'role', NULL, '01a26cbd-0347-7361-85fb-1e6fd707f54b', 'select', 'tabular', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-06af-75b4-a464-fb9e0c78314a', NULL, '2026-12-13 00:10:57.336266+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab8073ba-f689-11f1-86cd-0bacf16d6269', 'role', NULL, '01a26cbd-0347-7361-85fb-1e6fd707f54b', 'read_data', 'tabular', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-06e4-771d-8034-b4defb4c50a2', NULL, '2026-12-13 00:10:57.34644+00');
INSERT INTO "public"."grant_assignment" ("grant_id", "principal_type", "user_id", "role_id", "privilege", "resource_type", "project_id", "warehouse_id", "namespace_id", "tabular_id", "tag_definition_id", "created_at") VALUES ('ab81dc5a-f689-11f1-8922-771b19d313f4', 'role', NULL, '01a26cbd-0347-7361-85fb-1e6fd707f54b', 'apply', 'tag', NULL, NULL, NULL, NULL, '01a26cbd-06f1-772a-9e7a-47a57e74b269', '2026-12-13 00:10:57.355784+00');


ALTER TABLE "public"."grant_assignment" ENABLE TRIGGER ALL;

--
-- Data for Name: idempotency_record; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."idempotency_record" DISABLE TRIGGER ALL;



ALTER TABLE "public"."idempotency_record" ENABLE TRIGGER ALL;

--
-- Data for Name: table; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table" DISABLE TRIGGER ALL;

INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', NULL, '2026-12-13 00:10:56.475543+00', '2026-12-13 00:10:56.575869+00', '2', 11, 2, 1797120656572, 1000, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 0);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-04cb-7093-9ab3-8010d708db70', NULL, '2026-12-13 00:10:56.588445+00', NULL, '2', 2, 0, 1797120656588, 999, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 0);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-04e0-70c6-92bc-9c614b32f653', NULL, '2026-12-13 00:10:56.609005+00', '2026-12-13 00:10:56.67004+00', '3', 2, 2, 1797120656666, 999, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 35);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-0529-7143-af86-af3470071414', NULL, '2026-12-13 00:10:56.681649+00', '2026-12-13 00:10:56.730091+00', '3', 1, 0, 1797120656727, 999, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 0);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-0565-747a-bf01-35506934daaa', NULL, '2026-12-13 00:10:56.742285+00', NULL, '1', 1, 0, 1797120656742, 999, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 0);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-057c-7444-a69c-e57ad21d73e0', NULL, '2026-12-13 00:10:56.764474+00', NULL, '2', 1, 0, 1797120656764, 999, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 0);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-05d1-75ea-b610-cc6e01da18d3', NULL, '2026-12-13 00:10:56.849782+00', NULL, '2', 1, 0, 1797120656849, 999, '01a26cbd-03c0-75e2-9735-b809bf655a4a', 0);
INSERT INTO "public"."table" ("table_id", "metadata", "created_at", "updated_at", "table_format_version", "last_column_id", "last_sequence_number", "last_updated_ms", "last_partition_id", "warehouse_id", "next_row_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', NULL, '2026-12-13 00:10:56.88008+00', '2026-12-13 00:10:57.062053+00', '3', 20, 3, 1797120657058, 1003, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 140);


ALTER TABLE "public"."table" ENABLE TRIGGER ALL;

--
-- Data for Name: table_schema; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_schema" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', NULL, '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-04cb-7093-9ab3-8010d708db70', NULL, '2026-12-13 00:10:56.588445+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-04e0-70c6-92bc-9c614b32f653', NULL, '2026-12-13 00:10:56.609005+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-0529-7143-af86-af3470071414', NULL, '2026-12-13 00:10:56.681649+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-0565-747a-bf01-35506934daaa', NULL, '2026-12-13 00:10:56.742285+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-057c-7444-a69c-e57ad21d73e0', NULL, '2026-12-13 00:10:56.764474+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-05d1-75ea-b610-cc6e01da18d3', NULL, '2026-12-13 00:10:56.849782+00', NULL, '01a26cbd-03c0-75e2-9735-b809bf655a4a');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', NULL, '2026-12-13 00:10:56.88008+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_schema" ("schema_id", "table_id", "schema", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', NULL, '2026-12-13 00:10:56.942518+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_schema" ENABLE TRIGGER ALL;

--
-- Data for Name: table_snapshot; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_snapshot" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_snapshot" ("snapshot_id", "table_id", "parent_snapshot_id", "sequence_number", "manifest_list", "summary", "schema_id", "timestamp_ms", "created_at", "updated_at", "warehouse_id", "first_row_id", "assigned_rows", "key_id") VALUES (3001, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', NULL, 1, 's3://warehouse/hard/sales/eu/orders/metadata/snap-3001.avro', '{"operation": "append", "added-records": "100", "total-records": "100", "added-data-files": "2", "total-data-files": "2", "total-files-size": "2048", "total-delete-files": "0"}', 0, 1797120656000, '2026-12-13 00:10:56.548376+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, NULL, NULL);
INSERT INTO "public"."table_snapshot" ("snapshot_id", "table_id", "parent_snapshot_id", "sequence_number", "manifest_list", "summary", "schema_id", "timestamp_ms", "created_at", "updated_at", "warehouse_id", "first_row_id", "assigned_rows", "key_id") VALUES (3002, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 3001, 2, 's3://warehouse/hard/sales/eu/orders/metadata/snap-3002.avro', '{"operation": "append", "added-records": "50", "total-records": "150", "deleted-records": "0", "added-data-files": "1", "total-data-files": "3", "total-files-size": "3072", "deleted-data-files": "0", "removed-files-size": "0", "total-delete-files": "0"}', 0, 1797120657000, '2026-12-13 00:10:56.575869+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, NULL, NULL);
INSERT INTO "public"."table_snapshot" ("snapshot_id", "table_id", "parent_snapshot_id", "sequence_number", "manifest_list", "summary", "schema_id", "timestamp_ms", "created_at", "updated_at", "warehouse_id", "first_row_id", "assigned_rows", "key_id") VALUES (4001, '01a26cbd-04e0-70c6-92bc-9c614b32f653', NULL, 1, 's3://warehouse/hard/sales/eu/orders_v3/metadata/snap-4001.avro', '{"operation": "append", "added-records": "25", "total-records": "25", "added-data-files": "1", "total-data-files": "1", "total-files-size": "512", "total-delete-files": "0"}', 0, 1797120656000, '2026-12-13 00:10:56.67004+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 0, 25, NULL);
INSERT INTO "public"."table_snapshot" ("snapshot_id", "table_id", "parent_snapshot_id", "sequence_number", "manifest_list", "summary", "schema_id", "timestamp_ms", "created_at", "updated_at", "warehouse_id", "first_row_id", "assigned_rows", "key_id") VALUES (4002, '01a26cbd-04e0-70c6-92bc-9c614b32f653', 4001, 2, 's3://warehouse/hard/sales/eu/orders_v3/metadata/snap-4002.avro', '{"operation": "append", "added-records": "10", "total-records": "35", "added-data-files": "1", "total-data-files": "2", "total-files-size": "1024", "total-delete-files": "0"}', 0, 1797120657000, '2026-12-13 00:10:56.67004+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 25, 10, 'fixture-key-1');
INSERT INTO "public"."table_snapshot" ("snapshot_id", "table_id", "parent_snapshot_id", "sequence_number", "manifest_list", "summary", "schema_id", "timestamp_ms", "created_at", "updated_at", "warehouse_id", "first_row_id", "assigned_rows", "key_id") VALUES (5002, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 5001, 2, 's3://warehouse/hard/sales/eu/evolved/metadata/snap-5002.avro', '{"operation": "overwrite", "added-records": "40", "total-records": "115", "deleted-records": "25", "added-data-files": "2", "added-files-size": "2048", "total-data-files": "5", "total-files-size": "5120", "deleted-data-files": "1", "removed-files-size": "1024", "total-delete-files": "0"}', 1, 1797120657000, '2026-12-13 00:10:57.003889+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 100, 40, NULL);
INSERT INTO "public"."table_snapshot" ("snapshot_id", "table_id", "parent_snapshot_id", "sequence_number", "manifest_list", "summary", "schema_id", "timestamp_ms", "created_at", "updated_at", "warehouse_id", "first_row_id", "assigned_rows", "key_id") VALUES (5003, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 5002, 3, 's3://warehouse/hard/sales/eu/evolved/metadata/snap-5003.avro', '{"operation": "delete", "total-records": "110", "deleted-records": "5", "total-data-files": "5", "total-files-size": "5376", "added-delete-files": "1", "total-delete-files": "1", "added-position-deletes": "5"}', 1, 1797120658000, '2026-12-13 00:10:57.02265+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 140, 0, NULL);


ALTER TABLE "public"."table_snapshot" ENABLE TRIGGER ALL;

--
-- Data for Name: partition_statistics; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."partition_statistics" DISABLE TRIGGER ALL;

INSERT INTO "public"."partition_statistics" ("snapshot_id", "table_id", "statistics_path", "file_size_in_bytes", "created_at", "updated_at", "warehouse_id") VALUES (3002, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 's3://warehouse/hard/sales/eu/orders/metadata/part-stats-3002.parquet', 512, '2026-12-13 00:10:56.575869+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."partition_statistics" ENABLE TRIGGER ALL;

--
-- Data for Name: role_assignment; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."role_assignment" DISABLE TRIGGER ALL;

INSERT INTO "public"."role_assignment" ("role_id", "user_id", "created_at") VALUES ('01a26cbd-0347-7361-85fb-1e6fd707f54b', 'oidc~alice', '2026-12-13 00:10:56.237939+00');
INSERT INTO "public"."role_assignment" ("role_id", "user_id", "created_at") VALUES ('01a26cbd-0354-700c-b55b-4d0fd641c5bc', 'kubernetes~pipeline', '2026-12-13 00:10:56.25304+00');


ALTER TABLE "public"."role_assignment" ENABLE TRIGGER ALL;

--
-- Data for Name: role_assignment_sync; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."role_assignment_sync" DISABLE TRIGGER ALL;



ALTER TABLE "public"."role_assignment_sync" ENABLE TRIGGER ALL;

--
-- Data for Name: role_members_sync; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."role_members_sync" DISABLE TRIGGER ALL;



ALTER TABLE "public"."role_members_sync" ENABLE TRIGGER ALL;

--
-- Data for Name: role_membership; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."role_membership" DISABLE TRIGGER ALL;

INSERT INTO "public"."role_membership" ("parent_role_id", "member_role_id", "created_at") VALUES ('01a26cbd-0347-7361-85fb-1e6fd707f54b', '01a26cbd-0354-700c-b55b-4d0fd641c5bc', '2026-12-13 00:10:56.237939+00');


ALTER TABLE "public"."role_membership" ENABLE TRIGGER ALL;

--
-- Data for Name: tabular_field; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."tabular_field" DISABLE TRIGGER ALL;

INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 2);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 3);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 4);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 7);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 8);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 5);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 9);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 6);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 10);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 11);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04cb-7093-9ab3-8010d708db70', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04cb-7093-9ab3-8010d708db70', 2);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04e0-70c6-92bc-9c614b32f653', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04e0-70c6-92bc-9c614b32f653', 2);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0529-7143-af86-af3470071414', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0565-747a-bf01-35506934daaa', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-057c-7444-a69c-e57ad21d73e0', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-03c0-75e2-9735-b809bf655a4a', '01a26cbd-05d1-75ea-b610-cc6e01da18d3', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 2);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 3);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 4);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 5);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 6);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 7);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 8);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 9);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 10);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 11);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 13);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 14);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 15);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 12);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 16);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 17);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 18);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 19);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 20);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06af-75b4-a464-fb9e0c78314a', 1);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06af-75b4-a464-fb9e0c78314a', 2);
INSERT INTO "public"."tabular_field" ("warehouse_id", "tabular_id", "field_id") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06d5-77a9-b34e-bbad906c28c5', 1);


ALTER TABLE "public"."tabular_field" ENABLE TRIGGER ALL;

--
-- Data for Name: schema_field; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."schema_field" DISABLE TRIGGER ALL;

INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 1, NULL, 0, 'order_id', true, 'Order number', 'long', NULL, NULL, NULL, true);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 2, NULL, 1, 'placed_at', true, NULL, 'timestamptz', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 3, NULL, 2, 'amount', false, NULL, 'decimal', '{"scale": 2, "precision": 12}', NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 4, NULL, 3, 'customer', false, NULL, 'struct', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 7, 4, 0, 'customer_id', true, NULL, 'uuid', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 8, 4, 1, 'display_name', false, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 5, NULL, 4, 'items', false, NULL, 'list', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 9, 5, 0, 'element', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 6, NULL, 5, 'scores', false, NULL, 'map', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 10, 6, 0, 'key', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, 11, 6, 1, 'value', false, NULL, 'double', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04cb-7093-9ab3-8010d708db70', 0, 1, NULL, 0, 'event_id', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04cb-7093-9ab3-8010d708db70', 0, 2, NULL, 1, 'payload', false, NULL, 'binary', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04e0-70c6-92bc-9c614b32f653', 0, 1, NULL, 0, 'order_id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-04e0-70c6-92bc-9c614b32f653', 0, 2, NULL, 1, 'tag', false, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0529-7143-af86-af3470071414', 0, 1, NULL, 0, 'id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0565-747a-bf01-35506934daaa', 0, 1, NULL, 0, 'id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-057c-7444-a69c-e57ad21d73e0', 0, 1, NULL, 0, 'at', true, NULL, 'timestamptz', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-03c0-75e2-9735-b809bf655a4a', '01a26cbd-05d1-75ea-b610-cc6e01da18d3', 0, 1, NULL, 0, 'x', false, NULL, 'int', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 1, NULL, 0, 'id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 2, NULL, 1, 'sku', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 3, NULL, 2, 'sold_at', true, NULL, 'timestamp', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 4, NULL, 3, 'sold_on', false, NULL, 'date', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 5, NULL, 4, 'opened_at', false, NULL, 'time', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 6, NULL, 5, 'ratio', false, NULL, 'float', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 7, NULL, 6, 'qty', false, NULL, 'int', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 8, NULL, 7, 'flag', false, NULL, 'boolean', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 9, NULL, 8, 'digest', false, NULL, 'fixed', '{"length": 16}', NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 10, NULL, 9, 'legacy_note', false, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 11, NULL, 10, 'lines', false, NULL, 'list', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 13, 11, 0, 'element', false, NULL, 'struct', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 14, 13, 0, 'line_no', true, NULL, 'int', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 15, 13, 1, 'note', false, 'Free text', 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 12, NULL, 11, 'attrs', false, NULL, 'map', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 16, 12, 0, 'key', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 17, 12, 1, 'value', false, NULL, 'struct', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 0, 18, 17, 0, 'v', false, NULL, 'double', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 1, NULL, 0, 'id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 2, NULL, 1, 'sku', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 3, NULL, 2, 'sold_at', true, NULL, 'timestamp', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 4, NULL, 3, 'sold_on', false, NULL, 'date', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 5, NULL, 4, 'opened_at', false, NULL, 'time', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 6, NULL, 5, 'ratio', false, NULL, 'float', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 7, NULL, 6, 'quantity', false, NULL, 'int', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 8, NULL, 7, 'flag', false, NULL, 'boolean', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 9, NULL, 8, 'digest', false, NULL, 'fixed', '{"length": 16}', NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 11, NULL, 9, 'lines', false, NULL, 'list', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 12, 11, 0, 'element', false, NULL, 'struct', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 13, 12, 0, 'line_no', true, NULL, 'int', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 14, 12, 1, 'note', false, 'Free text', 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 15, NULL, 10, 'attrs', false, NULL, 'map', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 16, 15, 0, 'key', true, NULL, 'string', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 17, 15, 1, 'value', false, NULL, 'struct', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 18, 17, 0, 'v', false, NULL, 'double', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 19, NULL, 11, 'region', true, NULL, 'string', NULL, '"eu"', '"eu"', false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, 20, NULL, 12, 'priority', false, NULL, 'int', NULL, '0', '1', false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06af-75b4-a464-fb9e0c78314a', 0, 1, NULL, 0, 'order_id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06af-75b4-a464-fb9e0c78314a', 0, 2, NULL, 1, 'amount', false, NULL, 'decimal', '{"scale": 2, "precision": 12}', NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06af-75b4-a464-fb9e0c78314a', 1, 1, NULL, 0, 'order_id', true, NULL, 'long', NULL, NULL, NULL, false);
INSERT INTO "public"."schema_field" ("warehouse_id", "tabular_id", "schema_id", "field_id", "parent_field_id", "ordinal", "name", "required", "doc", "type_kind", "type_params", "initial_default", "write_default", "is_identifier") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-06d5-77a9-b34e-bbad906c28c5', 0, 1, NULL, 0, 'order_id', true, NULL, 'long', NULL, NULL, NULL, false);


ALTER TABLE "public"."schema_field" ENABLE TRIGGER ALL;

--
-- Data for Name: secret; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."secret" DISABLE TRIGGER ALL;

INSERT INTO "public"."secret" ("secret_id", "secret", "created_at", "updated_at") VALUES ('aae11676-f689-11f1-86cd-73eb53817288', '\xc30d040903024e57c4beb5a039807ed2bc01dfa675d2d6768ebc84190cafe3205a8b587ce2537dc6a1d63eac073264b4d11c245dc7704d50228b1adff896e4f4da461d19ffa15b5c3829ac6641f510a545895d9cc345c3bcb68767e4d45050c013b39cec934db49d3eaa9600c2d813654070533bf61130d98b4808dace7d437cb0e0e5e2218857986dacf34e4b4335ca52a3ea71d7469b43acb750d753b5bd72432f5b195f081265b95e2d6788c1c12fe755f403d6a797d34860c1a19f15cb615ca2aee05680904f24c0a57e38', '2026-12-13 00:10:56.302102+00', NULL);
INSERT INTO "public"."secret" ("secret_id", "secret", "created_at", "updated_at") VALUES ('aae5ccca-f689-11f1-89e1-73fad0316f7a', '\xc30d040903025bc47e1346a8c9fd68d2bc01184894186acb29037683f04374e5e1ffd1ed950dc0fc9584401e5996a286dbc03d3ec297deca415847adbab866b35cb5fe4877eb770babec354ed6b3026638ccae4460afdc4a8d63a14b3b42087a0663f451554582a1307f6d643293ea908f8795c84b6c33702940f8108209575e2c70d832efe342e1cf919578d48911ade04faed4b9f9696c9701b24bb363c2f191159f34331cab65290f7f6623bea109863997ddc275edf3108ebd736e5ef44b8ae84dd5dd7ae3768c160d3d54', '2026-12-13 00:10:56.333007+00', NULL);
INSERT INTO "public"."secret" ("secret_id", "secret", "created_at", "updated_at") VALUES ('aaeacdb0-f689-11f1-86cd-9383837ec401', '\xc30d04090302710aaaa956cfba906bd2bc0121368fa66057b226d63896a3f3742e9ff3eb26a8405daf10103408a3a60145d6132c31229f0bd10d358313bb7b7e66a56da7fed561de07bae0d7c7cd0f95cb98a3b9843027ed39889dd32cfdbd2e630873b8ec1a0d1f81701b418fa4e248d06c2f269d834207176f3e4735650e01bd304245f9f156d9b3387293fcfe2f9013d9ffff1fea9df3c7d8b3a47a0dbfe44fb9615b73b89ba36a04eba26c7e5ea0e0294301c5fefec6083a28ad2790204a112dd62e8229a99a6d45454358', '2026-12-13 00:10:56.366225+00', NULL);


ALTER TABLE "public"."secret" ENABLE TRIGGER ALL;

--
-- Data for Name: server; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."server" DISABLE TRIGGER ALL;

INSERT INTO "public"."server" ("single_row", "server_id", "terms_accepted", "open_for_bootstrap", "created_at", "updated_at") VALUES (true, '01a26cbc-f81b-74f4-be38-b0aeb8cf3756', true, false, '2026-12-13 00:10:53.030583+00', '2026-12-13 00:10:56.162822+00');


ALTER TABLE "public"."server" ENABLE TRIGGER ALL;

--
-- Data for Name: table_current_schema; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_current_schema" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04cb-7093-9ab3-8010d708db70', 0, '2026-12-13 00:10:56.588445+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04e0-70c6-92bc-9c614b32f653', 0, '2026-12-13 00:10:56.609005+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-0529-7143-af86-af3470071414', 0, '2026-12-13 00:10:56.681649+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-0565-747a-bf01-35506934daaa', 0, '2026-12-13 00:10:56.742285+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-057c-7444-a69c-e57ad21d73e0', 0, '2026-12-13 00:10:56.764474+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05d1-75ea-b610-cc6e01da18d3', 0, '2026-12-13 00:10:56.849782+00', NULL, '01a26cbd-03c0-75e2-9735-b809bf655a4a');
INSERT INTO "public"."table_current_schema" ("table_id", "schema_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, '2026-12-13 00:10:56.88008+00', '2026-12-13 00:10:56.942518+00', '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_current_schema" ENABLE TRIGGER ALL;

--
-- Data for Name: table_partition_spec; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_partition_spec" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', '{"fields": [{"name": "placed_at_day", "field-id": 1000, "source-id": 2, "transform": "day"}], "spec-id": 0}', '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-04cb-7093-9ab3-8010d708db70', '{"fields": [], "spec-id": 0}', '2026-12-13 00:10:56.588445+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-04e0-70c6-92bc-9c614b32f653', '{"fields": [], "spec-id": 0}', '2026-12-13 00:10:56.609005+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-0529-7143-af86-af3470071414', '{"fields": [], "spec-id": 0}', '2026-12-13 00:10:56.681649+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-0565-747a-bf01-35506934daaa', '{"fields": [], "spec-id": 0}', '2026-12-13 00:10:56.742285+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-057c-7444-a69c-e57ad21d73e0', '{"fields": [], "spec-id": 0}', '2026-12-13 00:10:56.764474+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-05d1-75ea-b610-cc6e01da18d3', '{"fields": [], "spec-id": 0}', '2026-12-13 00:10:56.849782+00', NULL, '01a26cbd-03c0-75e2-9735-b809bf655a4a');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', '{"fields": [{"name": "sold_day", "field-id": 1000, "source-id": 3, "transform": "day"}], "spec-id": 0}', '2026-12-13 00:10:56.88008+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_partition_spec" ("partition_spec_id", "table_id", "partition_spec", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', '{"fields": [{"name": "id_bucket", "field-id": 1001, "source-id": 1, "transform": "bucket[16]"}, {"name": "sku_prefix", "field-id": 1002, "source-id": 2, "transform": "truncate[4]"}, {"name": "sold_month", "field-id": 1003, "source-id": 3, "transform": "month"}], "spec-id": 1}', '2026-12-13 00:10:56.964071+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_partition_spec" ENABLE TRIGGER ALL;

--
-- Data for Name: table_default_partition_spec; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_default_partition_spec" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 0, '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04cb-7093-9ab3-8010d708db70', 0, '2026-12-13 00:10:56.588445+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04e0-70c6-92bc-9c614b32f653', 0, '2026-12-13 00:10:56.609005+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-0529-7143-af86-af3470071414', 0, '2026-12-13 00:10:56.681649+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-0565-747a-bf01-35506934daaa', 0, '2026-12-13 00:10:56.742285+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-057c-7444-a69c-e57ad21d73e0', 0, '2026-12-13 00:10:56.764474+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05d1-75ea-b610-cc6e01da18d3', 0, '2026-12-13 00:10:56.849782+00', NULL, '01a26cbd-03c0-75e2-9735-b809bf655a4a');
INSERT INTO "public"."table_default_partition_spec" ("table_id", "partition_spec_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1, '2026-12-13 00:10:56.88008+00', '2026-12-13 00:10:56.964071+00', '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_default_partition_spec" ENABLE TRIGGER ALL;

--
-- Data for Name: table_sort_order; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_sort_order" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', '{"fields": [{"direction": "asc", "source-id": 1, "transform": "identity", "null-order": "nulls-first"}], "order-id": 1}', '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-04cb-7093-9ab3-8010d708db70', '{"fields": [], "order-id": 0}', '2026-12-13 00:10:56.588445+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-04e0-70c6-92bc-9c614b32f653', '{"fields": [], "order-id": 0}', '2026-12-13 00:10:56.609005+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-0529-7143-af86-af3470071414', '{"fields": [], "order-id": 0}', '2026-12-13 00:10:56.681649+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-0565-747a-bf01-35506934daaa', '{"fields": [], "order-id": 0}', '2026-12-13 00:10:56.742285+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-057c-7444-a69c-e57ad21d73e0', '{"fields": [], "order-id": 0}', '2026-12-13 00:10:56.764474+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (0, '01a26cbd-05d1-75ea-b610-cc6e01da18d3', '{"fields": [], "order-id": 0}', '2026-12-13 00:10:56.849782+00', NULL, '01a26cbd-03c0-75e2-9735-b809bf655a4a');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', '{"fields": [{"direction": "asc", "source-id": 1, "transform": "identity", "null-order": "nulls-first"}], "order-id": 1}', '2026-12-13 00:10:56.88008+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_sort_order" ("sort_order_id", "table_id", "sort_order", "created_at", "updated_at", "warehouse_id") VALUES (2, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', '{"fields": [{"direction": "desc", "source-id": 3, "transform": "identity", "null-order": "nulls-last"}, {"direction": "asc", "source-id": 2, "transform": "identity", "null-order": "nulls-first"}], "order-id": 2}', '2026-12-13 00:10:56.9854+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_sort_order" ENABLE TRIGGER ALL;

--
-- Data for Name: table_default_sort_order; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_default_sort_order" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 1, '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04cb-7093-9ab3-8010d708db70', 0, '2026-12-13 00:10:56.588445+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04e0-70c6-92bc-9c614b32f653', 0, '2026-12-13 00:10:56.609005+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-0529-7143-af86-af3470071414', 0, '2026-12-13 00:10:56.681649+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-0565-747a-bf01-35506934daaa', 0, '2026-12-13 00:10:56.742285+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-057c-7444-a69c-e57ad21d73e0', 0, '2026-12-13 00:10:56.764474+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05d1-75ea-b610-cc6e01da18d3', 0, '2026-12-13 00:10:56.849782+00', NULL, '01a26cbd-03c0-75e2-9735-b809bf655a4a');
INSERT INTO "public"."table_default_sort_order" ("table_id", "sort_order_id", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', 2, '2026-12-13 00:10:56.88008+00', '2026-12-13 00:10:56.9854+00', '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_default_sort_order" ENABLE TRIGGER ALL;

--
-- Data for Name: table_encryption_keys; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_encryption_keys" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_encryption_keys" ("warehouse_id", "table_id", "key_id", "encrypted_key_metadata", "encrypted_by_id", "properties", "created_at", "updated_at") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0529-7143-af86-af3470071414', 'fixture-dek-1', '\x666978747572652d777261707065642d6b6579', 'fixture-kek-1', '{}', '2026-12-13 00:10:56.730091+00', NULL);


ALTER TABLE "public"."table_encryption_keys" ENABLE TRIGGER ALL;

--
-- Data for Name: table_metadata_log; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_metadata_log" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 1797120656475, 's3://warehouse/hard/01a26cbd-045b-706f-8e6c-4133ea1a3d9e/metadata/00000-01a26cbd-045b-706f-8e6c-4134dc6559a9.gz.metadata.json', '2026-12-13 00:10:56.548376+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (2, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 1797120656545, 's3://warehouse/hard/01a26cbd-045b-706f-8e6c-4133ea1a3d9e/metadata/00001-01a26cbd-04a1-7214-96dc-a31f474e3250.gz.metadata.json', '2026-12-13 00:10:56.575869+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (3, '01a26cbd-04e0-70c6-92bc-9c614b32f653', 1797120656608, 's3://warehouse/hard/01a26cbd-04e0-70c6-92bc-9c614b32f653/metadata/00000-01a26cbd-04e0-70c6-92bc-9c625e41f7d3.gz.metadata.json', '2026-12-13 00:10:56.67004+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (4, '01a26cbd-0529-7143-af86-af3470071414', 1797120656681, 's3://warehouse/hard/01a26cbd-0529-7143-af86-af3470071414/metadata/00000-01a26cbd-0529-7143-af86-af3514077c32.gz.metadata.json', '2026-12-13 00:10:56.730091+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (5, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120656880, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00000-01a26cbd-05ef-72ef-a5d0-49b0df1fffac.gz.metadata.json', '2026-12-13 00:10:56.924959+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (6, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120656921, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00001-01a26cbd-0619-7327-8899-d81922d517b8.gz.metadata.json', '2026-12-13 00:10:56.942518+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (7, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120656939, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00002-01a26cbd-062b-702d-9b71-4bb8ac73769a.gz.metadata.json', '2026-12-13 00:10:56.964071+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (8, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120656961, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00003-01a26cbd-0641-7731-a219-6d8005bac40e.gz.metadata.json', '2026-12-13 00:10:56.9854+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (9, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120656982, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00004-01a26cbd-0656-7184-975d-9d96eab5583e.gz.metadata.json', '2026-12-13 00:10:57.003889+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (10, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120657000, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00005-01a26cbd-0668-7250-b53f-da24b64c265e.gz.metadata.json', '2026-12-13 00:10:57.02265+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (11, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120657019, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00006-01a26cbd-067b-7497-ac6a-c1642b4ffdbf.gz.metadata.json', '2026-12-13 00:10:57.041893+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_metadata_log" ("sequence_number", "table_id", "timestamp", "metadata_file", "created_at", "updated_at", "warehouse_id") VALUES (12, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 1797120657038, 's3://warehouse/hard/01a26cbd-05ef-72ef-a5d0-49af99f687bb/metadata/00007-01a26cbd-068e-775a-b784-e1b18d68bc50.gz.metadata.json', '2026-12-13 00:10:57.062053+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_metadata_log" ENABLE TRIGGER ALL;

--
-- Data for Name: table_properties; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_properties" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_properties" ("table_id", "key", "value", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 'write.format.default', 'parquet', '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_properties" ("table_id", "key", "value", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 'owner', 'analytics', '2026-12-13 00:10:56.475543+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_properties" ("table_id", "key", "value", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', 'comment', 'has a history', '2026-12-13 00:10:57.062053+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_properties" ("table_id", "key", "value", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', 'owner', 'platform', '2026-12-13 00:10:56.88008+00', '2026-12-13 00:10:57.062053+00', '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_properties" ENABLE TRIGGER ALL;

--
-- Data for Name: table_refs; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_refs" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_refs" ("table_id", "table_ref_name", "snapshot_id", "retention", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 'main', 3002, '{"type": "branch", "max-snapshot-age-ms": 604800000, "min-snapshots-to-keep": 2}', '2026-12-13 00:10:56.548376+00', '2026-12-13 00:10:56.575869+00', '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_refs" ("table_id", "table_ref_name", "snapshot_id", "retention", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 'release', 3001, '{"type": "tag", "max-ref-age-ms": 2592000000}', '2026-12-13 00:10:56.575869+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_refs" ("table_id", "table_ref_name", "snapshot_id", "retention", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-04e0-70c6-92bc-9c614b32f653', 'main', 4002, '{"type": "branch"}', '2026-12-13 00:10:56.67004+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_refs" ("table_id", "table_ref_name", "snapshot_id", "retention", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-05ef-72ef-a5d0-49af99f687bb', 'main', 5003, '{"type": "branch"}', '2026-12-13 00:10:56.924959+00', '2026-12-13 00:10:57.02265+00', '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_refs" ENABLE TRIGGER ALL;

--
-- Data for Name: table_snapshot_log; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_snapshot_log" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_snapshot_log" ("sequence_number", "table_id", "snapshot_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES (1, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 3001, 1797120656000, '2026-12-13 00:10:56.548376+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_snapshot_log" ("sequence_number", "table_id", "snapshot_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES (2, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 3002, 1797120657000, '2026-12-13 00:10:56.575869+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_snapshot_log" ("sequence_number", "table_id", "snapshot_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES (3, '01a26cbd-04e0-70c6-92bc-9c614b32f653', 4002, 1797120657000, '2026-12-13 00:10:56.67004+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_snapshot_log" ("sequence_number", "table_id", "snapshot_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES (5, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 5002, 1797120657000, '2026-12-13 00:10:57.003889+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."table_snapshot_log" ("sequence_number", "table_id", "snapshot_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES (6, '01a26cbd-05ef-72ef-a5d0-49af99f687bb', 5003, 1797120658000, '2026-12-13 00:10:57.02265+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_snapshot_log" ENABLE TRIGGER ALL;

--
-- Data for Name: table_statistics; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."table_statistics" DISABLE TRIGGER ALL;

INSERT INTO "public"."table_statistics" ("snapshot_id", "table_id", "statistics_path", "file_size_in_bytes", "file_footer_size_in_bytes", "key_metadata", "blob_metadata", "created_at", "updated_at", "warehouse_id") VALUES (3002, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 's3://warehouse/hard/sales/eu/orders/metadata/stats-3002.puffin', 1024, 64, NULL, '[{"type": "apache-datasketches-theta-v1", "fields": [1], "snapshot-id": 3002, "sequence-number": 2}]', '2026-12-13 00:10:56.575869+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."table_statistics" ENABLE TRIGGER ALL;

--
-- Data for Name: tag; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."tag" DISABLE TRIGGER ALL;

INSERT INTO "public"."tag" ("tag_id", "tag_definition_id", "warehouse_id", "namespace_id", "tabular_id", "field_id", "value", "source", "created_at", "updated_at") VALUES ('01a26cbd-0734-7768-a43f-41c067941432', '01a26cbd-06fc-763a-acdd-eccab6e26714', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, NULL, NULL, 'platform', 'manual', '2026-12-13 00:10:57.2045+00', NULL);
INSERT INTO "public"."tag" ("tag_id", "tag_definition_id", "warehouse_id", "namespace_id", "tabular_id", "field_id", "value", "source", "created_at", "updated_at") VALUES ('01a26cbd-0741-71d5-9256-512ee0eed178', '01a26cbd-0704-726b-97c6-918cdabf3c2d', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', '01a26cbd-0430-7310-ac0f-367a64ea20cd', NULL, NULL, 'gold', 'manual', '2026-12-13 00:10:57.217595+00', NULL);
INSERT INTO "public"."tag" ("tag_id", "tag_definition_id", "warehouse_id", "namespace_id", "tabular_id", "field_id", "value", "source", "created_at", "updated_at") VALUES ('01a26cbd-074d-73ac-867a-dc93a5c63502', '01a26cbd-06f1-772a-9e7a-47a57e74b269', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', NULL, NULL, 'manual', '2026-12-13 00:10:57.229193+00', NULL);
INSERT INTO "public"."tag" ("tag_id", "tag_definition_id", "warehouse_id", "namespace_id", "tabular_id", "field_id", "value", "source", "created_at", "updated_at") VALUES ('01a26cbd-0759-71de-8d4d-1275abb9e659', '01a26cbd-0704-726b-97c6-918cdabf3c2d', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-06af-75b4-a464-fb9e0c78314a', NULL, 'silver', 'manual', '2026-12-13 00:10:57.241605+00', NULL);
INSERT INTO "public"."tag" ("tag_id", "tag_definition_id", "warehouse_id", "namespace_id", "tabular_id", "field_id", "value", "source", "created_at", "updated_at") VALUES ('01a26cbd-0763-7771-9b71-ce7e3c4f5bb9', '01a26cbd-06fc-763a-acdd-eccab6e26714', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-06e4-771d-8034-b4defb4c50a2', NULL, 'platform', 'manual', '2026-12-13 00:10:57.251915+00', NULL);
INSERT INTO "public"."tag" ("tag_id", "tag_definition_id", "warehouse_id", "namespace_id", "tabular_id", "field_id", "value", "source", "created_at", "updated_at") VALUES ('01a26cbd-0775-751c-8a2a-9d034d88212e', '01a26cbd-06f1-772a-9e7a-47a57e74b269', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', NULL, '01a26cbd-045b-706f-8e6c-4133ea1a3d9e', 8, NULL, 'manual', '2026-12-13 00:10:57.26927+00', NULL);


ALTER TABLE "public"."tag" ENABLE TRIGGER ALL;

--
-- Data for Name: tag_allowed_value; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."tag_allowed_value" DISABLE TRIGGER ALL;

INSERT INTO "public"."tag_allowed_value" ("tag_definition_id", "value", "created_at") VALUES ('01a26cbd-0704-726b-97c6-918cdabf3c2d', 'bronze', '2026-12-13 00:10:57.156793+00');
INSERT INTO "public"."tag_allowed_value" ("tag_definition_id", "value", "created_at") VALUES ('01a26cbd-0704-726b-97c6-918cdabf3c2d', 'silver', '2026-12-13 00:10:57.156793+00');
INSERT INTO "public"."tag_allowed_value" ("tag_definition_id", "value", "created_at") VALUES ('01a26cbd-0704-726b-97c6-918cdabf3c2d', 'gold', '2026-12-13 00:10:57.156793+00');


ALTER TABLE "public"."tag_allowed_value" ENABLE TRIGGER ALL;

--
-- Data for Name: task; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."task" DISABLE TRIGGER ALL;

INSERT INTO "public"."task" ("task_id", "warehouse_id", "queue_name", "status", "picked_up_at", "scheduled_for", "attempt", "parent_task_id", "created_at", "updated_at", "task_data", "entity_id", "last_heartbeat_at", "progress", "execution_details", "entity_name", "entity_type", "project_id", "resource_demand") VALUES ('01a26cbd-05c5-738c-88d1-fdc52c1c55d4', '01a26cbd-0395-75bf-921d-93c78fc3e1b4', 'tabular_purge', 'scheduled', NULL, '2026-12-13 00:10:56.834058+00', 0, NULL, '2026-12-13 00:10:56.834058+00', NULL, '{"tabular_location": "s3://warehouse/hard/01a26cbd-05ad-75ba-8917-8441d7f44c5a"}', '01a26cbd-05ad-75ba-8917-8441d7f44c5a', NULL, 0, NULL, '{logs,scratch}', 'table', '00000000-0000-0000-0000-000000000000', NULL);
INSERT INTO "public"."task" ("task_id", "warehouse_id", "queue_name", "status", "picked_up_at", "scheduled_for", "attempt", "parent_task_id", "created_at", "updated_at", "task_data", "entity_id", "last_heartbeat_at", "progress", "execution_details", "entity_name", "entity_type", "project_id", "resource_demand") VALUES ('01a26cbd-05e3-70e0-b604-edf135bbfba8', '01a26cbd-03c0-75e2-9735-b809bf655a4a', 'soft_deletion', 'scheduled', NULL, '2026-12-14 00:10:56.867709+00', 0, NULL, '2026-12-13 00:10:56.867646+00', NULL, '{"deletion_kind": "purge"}', '01a26cbd-05d1-75ea-b610-cc6e01da18d3', NULL, 0, NULL, '{staging,retired}', 'table', '00000000-0000-0000-0000-000000000000', NULL);


ALTER TABLE "public"."task" ENABLE TRIGGER ALL;

--
-- Data for Name: task_config; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."task_config" DISABLE TRIGGER ALL;



ALTER TABLE "public"."task_config" ENABLE TRIGGER ALL;

--
-- Data for Name: task_log; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."task_log" DISABLE TRIGGER ALL;



ALTER TABLE "public"."task_log" ENABLE TRIGGER ALL;

--
-- Data for Name: task_schedule; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."task_schedule" DISABLE TRIGGER ALL;

INSERT INTO "public"."task_schedule" ("schedule_id", "project_id", "warehouse_id", "queue_name", "schedule_key", "interval_seconds", "anchor", "payload", "enabled", "next_run_at", "missed_runs", "spec_version", "created_at", "updated_at") VALUES ('349276ec-40d1-5bbe-bc23-44e8d4d24bf6', '00000000-0000-0000-0000-000000000000', NULL, 'task_log_cleanup', 'default', 86400, '2026-12-12 14:00:47.165281+00', '{}', true, '2026-12-13 14:00:47.165281+00', 0, 1, '2026-12-13 00:10:56.16477+00', NULL);
INSERT INTO "public"."task_schedule" ("schedule_id", "project_id", "warehouse_id", "queue_name", "schedule_key", "interval_seconds", "anchor", "payload", "enabled", "next_run_at", "missed_runs", "spec_version", "created_at", "updated_at") VALUES ('f00dee84-7b09-5f35-b5f0-ce7846633864', '01a26cbd-0387-77f7-83cf-502960bb3c48', NULL, 'task_log_cleanup', 'default', 86400, '2026-12-12 03:24:40.264141+00', '{}', true, '2026-12-13 03:24:40.264141+00', 0, 1, '2026-12-13 00:10:56.263744+00', NULL);


ALTER TABLE "public"."task_schedule" ENABLE TRIGGER ALL;

--
-- Data for Name: view_properties; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."view_properties" DISABLE TRIGGER ALL;

INSERT INTO "public"."view_properties" ("view_id", "key", "value", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 'owner', 'analytics', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."view_properties" ENABLE TRIGGER ALL;

--
-- Data for Name: view_representation; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."view_representation" DISABLE TRIGGER ALL;

INSERT INTO "public"."view_representation" ("view_representation_id", "view_version_id", "view_id", "typ", "sql", "dialect", "created_at", "updated_at", "warehouse_id") VALUES ('ab5a644a-f689-11f1-89e1-b7bccd979f3f', 2, '01a26cbd-06af-75b4-a464-fb9e0c78314a', 'sql', 'SELECT order_id FROM orders', 'spark', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_representation" ("view_representation_id", "view_version_id", "view_id", "typ", "sql", "dialect", "created_at", "updated_at", "warehouse_id") VALUES ('ab5a6508-f689-11f1-89e1-b32b57b37a7d', 2, '01a26cbd-06af-75b4-a464-fb9e0c78314a', 'sql', 'SELECT order_id FROM orders', 'trino', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_representation" ("view_representation_id", "view_version_id", "view_id", "typ", "sql", "dialect", "created_at", "updated_at", "warehouse_id") VALUES ('ab5a6558-f689-11f1-89e1-636da05386b6', 1, '01a26cbd-06af-75b4-a464-fb9e0c78314a', 'sql', 'SELECT order_id, amount FROM orders', 'spark', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_representation" ("view_representation_id", "view_version_id", "view_id", "typ", "sql", "dialect", "created_at", "updated_at", "warehouse_id") VALUES ('ab5a659e-f689-11f1-89e1-ff31d85ea276', 1, '01a26cbd-06af-75b4-a464-fb9e0c78314a', 'sql', 'SELECT order_id, amount FROM orders', 'trino', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_representation" ("view_representation_id", "view_version_id", "view_id", "typ", "sql", "dialect", "created_at", "updated_at", "warehouse_id") VALUES ('ab5cb2ea-f689-11f1-8249-0f99fc521d8b', 1, '01a26cbd-06d5-77a9-b34e-bbad906c28c5', 'sql', 'SELECT order_id FROM prod.sales.eu.orders', 'spark', '2026-12-13 00:10:57.109112+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."view_representation" ENABLE TRIGGER ALL;

--
-- Data for Name: view_version_log; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."view_version_log" DISABLE TRIGGER ALL;

INSERT INTO "public"."view_version_log" ("view_id", "version_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 1, '2026-12-13 00:10:57.071+00', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_version_log" ("view_id", "version_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06af-75b4-a464-fb9e0c78314a', 2, '2026-12-13 00:10:56+00', '2026-12-13 00:10:57.09204+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');
INSERT INTO "public"."view_version_log" ("view_id", "version_id", "timestamp", "created_at", "updated_at", "warehouse_id") VALUES ('01a26cbd-06d5-77a9-b34e-bbad906c28c5', 1, '2026-12-13 00:10:57.109+00', '2026-12-13 00:10:57.109112+00', NULL, '01a26cbd-0395-75bf-921d-93c78fc3e1b4');


ALTER TABLE "public"."view_version_log" ENABLE TRIGGER ALL;

--
-- Data for Name: warehouse_statistics; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."warehouse_statistics" DISABLE TRIGGER ALL;

INSERT INTO "public"."warehouse_statistics" ("warehouse_id", "number_of_views", "number_of_tables", "timestamp", "created_at", "updated_at") VALUES ('01a26cbd-03e3-7431-af79-1a2079388704', 0, 0, '2026-12-13 00:00:01+00', '2026-12-13 00:10:56.366117+00', NULL);
INSERT INTO "public"."warehouse_statistics" ("warehouse_id", "number_of_views", "number_of_tables", "timestamp", "created_at", "updated_at") VALUES ('01a26cbd-03c0-75e2-9735-b809bf655a4a', 0, 1, '2026-12-13 00:00:01+00', '2026-12-13 00:10:56.332736+00', '2026-12-13 00:10:56.849782+00');
INSERT INTO "public"."warehouse_statistics" ("warehouse_id", "number_of_views", "number_of_tables", "timestamp", "created_at", "updated_at") VALUES ('01a26cbd-0395-75bf-921d-93c78fc3e1b4', 2, 7, '2026-12-13 00:00:01+00', '2026-12-13 00:10:56.301725+00', '2026-12-13 00:10:57.109112+00');


ALTER TABLE "public"."warehouse_statistics" ENABLE TRIGGER ALL;

--
-- Data for Name: warehouse_statistics_history; Type: TABLE DATA; Schema: public; Owner: -
--

ALTER TABLE "public"."warehouse_statistics_history" DISABLE TRIGGER ALL;



ALTER TABLE "public"."warehouse_statistics_history" ENABLE TRIGGER ALL;

--
-- Name: cache_change_log_id_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('"public"."cache_change_log_id_seq"', 14, true);


--
-- Name: table_metadata_log_sequence_number_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('"public"."table_metadata_log_sequence_number_seq"', 12, true);


--
-- Name: table_snapshot_log_sequence_number_seq; Type: SEQUENCE SET; Schema: public; Owner: -
--

SELECT pg_catalog.setval('"public"."table_snapshot_log_sequence_number_seq"', 6, true);


--
-- PostgreSQL database dump complete
--

\unrestrict AyY1gZOvSHNh3DW8oztAfdjp1U9sIKdH4ipRZnWoJR3YntQ9gA4sELOavVsyd9w

