# Mapeamento de sanitização dos commits locais

A base publicada `5d5f6fb274e02d4227ad134c44fd3b6e60cfb6a0` não foi reescrita. Os hashes originais abaixo são referências históricas das evidências; os equivalentes sanitizados preservam topologia e metadados, com substituição portátil de caminhos. A revisão originalmente testada não deve ser confundida com o APK instalado, cuja origem permanece não comprovada. O worktree de testes `185fdcc` / `56fac82` permanece baseado no histórico original e não deve ser integrado diretamente, pois reintroduziria esse histórico.

| Original | Sanitizado |
|---|---|
| `dd365f86bd877d5273dd6e417bbd26503ec9a432` | `887ff03f2298fe33aa4572141ec52c1113bec48a` |
| `3753d773bb411d585409d2c6eab2bbbd7e0a8c79` | `9820896f55bea4cb746a86f7b3d0e8f61bc7bde6` |
| `d12112f5d20c0d44f1305202aa74f558a5b603c1` | `048d671b87627ede818b38134048f396a9053f3b` |
| `53dad6e59e8140a29b5603b700bc58689f403b16` | `d84532364aebdf006d28bd46bbc47497c6a4710e` |
| `25d9b21ddd298947500494e52d30f76669c2633e` | `28298ee08c747bad8dbc1882bd1c504daac7eed3` |
| `5829b0e1c7f1ecdac1e662dba2a515919ff20a21` | `abecb8cc30f2efd003e0809a1c83d26089a6d46b` |
| `61d80d80e2a829f67402499616e85976742ce035` | `0a7124089d8d74283323fb053c629993bd45a991` |
| `4423778e5c7f95392e916be54bf02e48cab5af1c` | `e32738be969ea8380f5e513fd9b2bec9e66d55dd` |
| `5a2ba4a86c75091f1e0cd09734cdcea23698986b` | `b29868cc692de890806b828542eef65f29d5fa26` |
| `cbd94807d85f99d31f18eafca57c95765a69c439` | `4aabf5e8e8f42019502e100666c109f478535750` |
| `94c44c2728ff92aa74f7475c721001158de45c76` | `4a139d9307f8d473e9dfd5244862206c87023c85` |
| `dc700218325da99a25df09b0155b06c94380da0e` | `49bbf0b3bea6666d7bbeea499719327e60f6f49b` |
| `f28a62b2977f731a0819cdf69d932644591d31cc` | `6e213813f6d2f5cfb4c29ca9bffab5faacd2dd0b` |

Os três merges e a ordem de seus pais foram preservados. O teste direcionado `flutter test test/funcionalidades/veiculos/estado_garagem_test.dart` passou com seis testes no worktree sanitizado. A validação do Mobile UAT e a revisão instalada permanecem pendentes.
