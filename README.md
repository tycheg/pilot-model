# Pilot: model

The product engineers' part: a ReasonR module with entities, commands, queries, apps and screens on primitives, texts, acceptance tests, fakes of external systems (`*.fake.rr`) and the `acme` extension. It starts as a copy of the taxi example (`examples/taxi`); the pilot replaces it with the real model. Sources follow the project parts (RFC §23): contexts `src/contexts/Ordering/` and `src/contexts/Dispatch/` linked by ACL (`*.acl.rr`, RFC §23.2), apps `src/apps/<App>/`, the extension `src/extensions/acme/`. Rules for working with a model are in [AGENTS.md](https://github.com/tycheg/reasonr-compiler/blob/main/AGENTS.md) of the compiler and, for running it, of the [engine](https://github.com/tycheg/reasonr-engine/blob/main/AGENTS.md).

The model runs on the taxi platform image: the engine with its own adapters and the UI build with own primitives. `reasonr.yaml` sets the sources (`src`) and the image (`taxi-engine` of the needed version); `reasonr` takes it locally or from the platform registry, otherwise it says where to get it; [pilot-platform](https://github.com/tycheg/pilot-platform) builds it (`make images` there). A product engineer needs `reasonr` (the compiler) and Docker; `--driver web` also needs `reasonrd` with a browser (`make tools` installs both, the browser — `reasonrd web install`):

```sh
make tools                              # reasonr and reasonrd of the released framework into $(go env GOPATH)/bin
reasonr mod download                    # the auth module into the module cache (reasonr.lock)
reasonr fmt -w                          # project sources: src from reasonr.yaml
reasonr check                           # the base model and all extensions
reasonr test                            # acceptance tests in memory, in the platform image
reasonr test src/contexts/Ordering/order.test.rr:25   # one test: the one containing the line
reasonr test --driver api,web           # the same through the API and through UI places (as in the pipeline)
reasonr dev                             # http://localhost:8080/ui/ — a real database, the platform engine and UI, fakes
```

`reasonr dev` starts the debug environment the platform puts into the image (`docker compose`: PostgreSQL and the engine in test mode) and watches `src`: `*.rr` changes are picked up, model errors go to the log while the previous program keeps working. Data lives in the debug database and survives restarts. Fakes work only in test mode; signing into the UI is choosing the caller.

Without the image — `platform: { command: reasonrd }` in `reasonr.yaml` or the standard engine directly: everything in memory, fakes instead of integrations, the standard catalog draws own primitives (`Tag`):

```sh
reasonrd test src
reasonrd dev src
```

The other pilot parts read the model by version: a release of this repository is a tag `vX.Y.Z`, and `make deps` of [pilot-integrations](https://github.com/tycheg/pilot-integrations), [pilot-ui](https://github.com/tycheg/pilot-ui) and [pilot-platform](https://github.com/tycheg/pilot-platform) checks it out. `make check` runs what CI does: formatting, `reasonr check` and the acceptance tests on the standard engine.
