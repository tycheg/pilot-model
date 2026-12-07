# Pilot: model

The product engineers' part: **Fareline**, a multi-city taxi dispatch service for one taxi company per tenant, written in ReasonR. The sources follow the project parts (RFC §23): fourteen bounded contexts in `src/contexts/` linked only by ACLs (`*.acl.rr`), the apps in `src/apps/`, and the demo data: the Austin metro area ("Fareline in Austin") and a day of rides for the dispatch robot ("A day of rides"). Rules for working with a model are in [AGENTS.md](https://github.com/tycheg/reasonr-compiler/blob/main/AGENTS.md) of the compiler and, for running it, of the [engine](https://github.com/tycheg/reasonr-engine/blob/main/AGENTS.md).

| Context | What | Stage |
|---|---|---|
| `Organization` | The company's settings, bases, legal entities, the staff (employees, invitations, tags, work schedules) and the roles an administrator composes from the model's permissions and scopes, with the bases they reach | T0–T2 |
| `Geo` | Regions with their time zones, cities; the map services (address search, routes) other contexts reach through their ACL | T0–T1 |
| `Fleet` | Vehicle classes and their groups, makes, models, colors; vehicles under review with their photos, vehicle groups, their types and pay plans | T0–T2 |
| `Drivers` | Drivers: the application, the license and the ID with their photos and their review, the base, tags, the vehicle, suspension, deactivation, dispatchers' notes | T1–T2 |
| `Dispatch` | Units with their positions in H3 cells and their vehicles' class; a job as a machine with timeouts: rides ahead, the robot's offers to the units nearby (`Matching`: the units and jobs it reads, a unit gone free asking for the nearest job), assignment, confirmation, timing | T1–T3, T7 |
| `Booking`, `Pricing` | Rides booked by a rider, a business member or an operator, the fare of every class; rate cards with extras, out-of-area bands on the map, surcharges, surges and their cap | T1–T4 |
| `Riders`, `Corporate`, `Payments` | Riders with reward points, vouchers and promo codes; business accounts with members and their limits; card payments on Stripe (a hold, the capture, refunds); drivers' cards and top-ups of their balance (a charge) | T4, T6 |
| `Billing` | The drivers' ledger: an account per approved driver with its balance and the limit below which the driver may not work (Dispatch takes them off duty); a completed ride's commission by class from a minimum fare, the card fee, the points a rider spent; work passes paid with the next ride whose commission replaces the class's for their hours; fines and bonuses in the ledger's categories; a cash desk per base (deposits, payouts, the hand-over to the bank); card top-ups | T6 |
| `Reporting` | Counters kept as the facts happen and the reports over them: rides and revenue by day and class; a driver's day and month (rides by payment, fares, the commission, passes, top-ups, cash in and out, earnings, offers declined and let lapse, jobs not confirmed, minutes on duty), a base's day and its rides, a cash desk's day by category, work passes sold, new drivers, a business account's rides, an agent's day (calls, time talking, rides booked, minutes on shift, taking calls and away), a line's day | T3, T6 |
| `Telephony` | The call center over the PBX (`Pbx`, FreeSWITCH): phone lines, queues, agents' desks with their softphones; calls as a machine — the IVR's menus by the caller's ride (a rider cancels a ride without a driver, talks to the driver of one; a driver calls the rider), the queue, an agent's ring and conversation, a conference of three, a rider and a driver left talking; calls the apps ask for; recordings | T5 |
| `Messaging` | Announcements to the drivers of some bases, fanned out to each: the feed, the app on duty, a push off duty; drivers' chats with the office and SOS; riders' and drivers' tickets with their topics and states; bulletins on the agents' board; the devices that get pushes; riders hearing of their driver (a push, or a text message for a ride booked by phone) and business accounts of their work rides by mail — over `Push`, `Sms` and `Mail` | T7 |

Access: a signed-in user of the identity provider (the module `Auth`) acts as an employee everywhere; the roles of the employee's record give the permissions, and one without roles may do nothing. A company administrator has the role `admin`. Each context that the staff works in has its own configurable actor `Staff`, whose grants are the employee's, through the context's ACL of `Organization`. A new employee is invited: the invited person signs in and accepts the invitation by its link. Scopes limit the records: a role grants `Drivers.AllDrivers` or `Drivers.BaseDrivers` (and `Fleet.AllVehicles` or `Fleet.BaseVehicles`), and the scopes by base see the bases the role reaches. Drivers and Fleet keep their own copies of the company's bases (and Drivers of its tags and vehicles), kept by their ACLs.

A context's files are grouped in folders: `context.rr` at the top, then `model/` (aggregates, actors, values, enums, external systems), `screens/` (the office's screens and the apps' layouts, `*.app.rr`), `primitives/` (the context's own primitives), `acl/` (ACLs of other contexts and fakes of external systems), `tests/`, `demo/`, `perf/` and `i18n/` (texts). A folder only groups: a file's kind is its suffix.

The idioms every context includes are the project's traits in `src/traits/` (`Archivable`).

Own primitives are a context's own when they show its types — Booking's rider map and ride sheet (`RideMap`, `RideRequest`, `ClassOptions`, `RiderPayment`, `AlertsPrompt`), Payments' `CardForm` (a card for Stripe), Telephony's `Softphone` (the agent's phone in the browser) — and shared in `src/primitives/` when several contexts use them (`Money`, `PointInput`, a point chosen on the map, `PushToken`, the device's token for notifications); [pilot-ui](https://github.com/tycheg/pilot-ui) draws them, and until it does the automatic UI stands in their place: `reasonrd dev --ui <pilot-ui build>` shows them.

The apps are `Office` (the agent's desk with the softphone, the company, the staff, the reference data, drivers and their review, the fleet's vehicles, rates and prices, booking rides by phone, the dispatch board and map, riders, payments, business accounts, the call center's calls, agents, lines, queues and recordings, messages — announcements, driver chats, tickets and their topics, bulletins and the agents' board — driver billing — accounts, cash desks, work passes, ledger categories, the terms — and the reports), `Driver` (the profile with the application and the documents, going on duty, offers, the current job step by step, earnings by day and week, the balance with its ledger and work passes, a top-up by card, messages — announcements, the chat with the office, SOS — help with tickets, notifications on the device, a call to the rider or the office), `Rider` (booking with the fare of each class, the ride followed live, cards, the account, a call to the driver or the office, help with tickets, notifications on the device) and `Business` (work rides within a member's limit, the account's members); stage T8. An administrator opens an app as one of its users from the office (`OpenAs`; the engine's `impersonation.roles`). Every public command and query is covered by acceptance tests on `memory`, `api` and `web`: `reasonrd test --driver memory,api,web --coverage ui,transitions,model src` reports no UI place, no machine transition and no command, query or event no test went through; a race between a check before the unit of work and the unit itself (a booking checks the member, the points and the promo code in its prepare) is tested with `meanwhile`, which runs other steps between the two. Two errors guard an invariant no public path breaks, so they are marked `@invariant` and no test is asked of them: a card that pays rides is active (`Payments.Card.unusable`), and an agent in a conference has two parties (`Telephony.Agent.notInConversation`).

The apps are in English with a German translation: `texts.de.rr` in each context's `i18n/` and in each app (the user or the browser picks the language).

A customer with its own rules is an extension (RFC §21): `src/extensions/lonestar` — Lone Star Cabs prices the miles of a long ride past the fifteenth at half the rate (it replaces Pricing's rule `fareOfRoute`) and books no cash ride over $100. Every base test runs on it too, with its own tests (`ok src [lonestar] tests: …`).

The demo data are the Austin metro area ("Fareline in Austin": 200 drivers with their vehicles at three bases, 120 riders and a day of 150 rides, the company's settings, staff, billing, the call center and messages) and a day of rides for the dispatch robot ("A day of rides"). The load tests are `*.perf.rr`: a thousand units reporting their positions, the robot's search of the nearest units, the evening peak of bookings and calls (`reasonrd perf load --rate 200/s …`); the live board's subscribers are pilot-platform's.

The model runs on the Fareline platform image: the engine with its own adapters and the UI build with own primitives. `reasonr.yaml` sets the sources (`src`) and the image (`fareline-engine` of the needed version); `reasonr` takes it locally or from the platform registry, otherwise it says where to get it; [pilot-platform](https://github.com/tycheg/pilot-platform) builds it (`make images` there). A product engineer needs `reasonr` (the compiler) and Docker; `--driver web` also needs `reasonrd` with a browser (`make tools` installs both, the browser — `reasonrd web install`):

```sh
make tools                              # reasonr and reasonrd of the released framework into $(go env GOPATH)/bin
reasonr mod download                    # the auth module into the module cache (reasonr.lock)
reasonr fmt -w                          # project sources: src from reasonr.yaml
reasonr check                           # the base model and all extensions
reasonr test                            # acceptance tests in memory, in the platform image
reasonr test src/contexts/Fleet/tests/fleet.test.rr:25   # one test: the one containing the line
reasonr test --driver api,web           # the same through the API and through UI places (as in the pipeline)
reasonrd perf load --rate 200/s --duration 1m --ramp 10s -run positions src   # a load test
reasonr dev                             # http://localhost:8080/ui/ — a real database, the platform engine and UI, fakes
```

`reasonr dev` starts the debug environment the platform puts into the image (`docker compose`: PostgreSQL and the engine in test mode) and watches `src`: `*.rr` changes are picked up, model errors go to the log while the previous program keeps working. Data lives in the debug database and survives restarts. Fakes work only in test mode; signing into the UI is choosing the caller.

Without the image — `platform: { command: reasonrd }` in `reasonr.yaml` or the standard engine directly: everything in memory, fakes instead of integrations, the standard catalog draws own primitives:

```sh
reasonrd test src
reasonrd dev src
```

The other pilot parts read the model by version: a release of this repository is a tag `vX.Y.Z`, and `make deps` of [pilot-integrations](https://github.com/tycheg/pilot-integrations), [pilot-ui](https://github.com/tycheg/pilot-ui) and [pilot-platform](https://github.com/tycheg/pilot-platform) checks it out. `make check` runs what CI does: formatting, `reasonr check` and the acceptance tests on the standard engine.
