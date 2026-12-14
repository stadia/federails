# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

<!--
Quick remainder of the possible sections:
-----------------------------------------
### Added
  for new features.
### Changed
  for changes in existing functionality.
### Deprecated
  for soon-to-be removed features.
### Removed
  for now removed features.
### Fixed
  for any bug fixes.
### Security
  in case of vulnerabilities.
### Maintenance
  in case of rework, dependencies change

Please, keep them in this order when updating.

Breaking changes should be prefixed by `[**BREAKING**]` (without the quotes), to stand out.
-->

## [Unreleased]

### Changed

- [**BREAKING**] Merged GitLab v0.12.0. `Fedipub::Block#target_actor` is renamed `blocked_actor` (column
  `blocked_actor_id`) to match GitLab's blocks; its `create_fedipub_blocks` migration renames this fork's column. Block
  activities received from distant actors are still stored, so a block's actor isn't always local
- [**BREAKING**] This fork's `Fedipub::Client::*Resource` serializers are removed along with GitLab's client code
- [**BREAKING**] `Fedipub.logger` is GitLab's `Fedipub::Logger` singleton; `Fedipub::Configuration.logger` and
  `config.logger` are removed. Set `Fedipub.logger = my_logger` instead
- [**BREAKING**] Inbox activity handling lives in GitLab's `Fedipub::ActivityHandlers::*Handler` classes
  (`Follow`, `AcceptFollow`, `UndoFollow`, `Delete`, `UndoDelete`, plus this fork's `RejectFollow`, `Like`, `UndoLike`,
  `Announce`, `UndoAnnounce`, `Block` and `UndoBlock`) with a single `perform` method; the `Fediverse::Inbox::*Handler`
  modules are removed. Behavior is unchanged
- Incoming HTTP signatures must cover `(request-target) host date` for draft-cavage-12, or `@method @target-uri` for
  RFC9421, plus the body digest (`digest` / `content-digest`) on requests with a body
- draft-cavage-12 signatures with a `Date` more than 12 hours old or 1 hour in the future are rejected; RFC9421 signatures
  must carry `created`, no older than 15 minutes and no more than 1 hour in the future
- Inbox endpoints check that `Content-Digest` / `Digest` match the request body
- RFC9421 requests with several signature labels are accepted when one of them is valid
- Signed GETs follow redirects by signing the request again for the new target; POSTs no longer follow redirects, and a
  redirected inbox is a permanent delivery failure
- The application actor can be fetched without a signature, advertises the FEP-844e context, and only lists FEP-2677 /
  FEP-d556 when `enable_discovery` is on
- `Fediverse::Signature.verify_sender!` returns the actor whose key verified the request

### Fixed

- [#13](https://github.com/stadia/federails/issues/13) - `Fedipub::Actor#sync!` tombstones a distant actor whose
  server answers 410 Gone instead of raising `ActiveRecord::RecordNotFound`; `Fedipub::Maintenance::ActorsUpdater` reports it as `:tombstoned`
  - `Fediverse::Webfinger::GoneError` (an `ActiveRecord::RecordNotFound` subclass) distinguishes HTTP 410
  - Failed remote restoration preserves the original deletion date and returns false
  - HTTP and linked-data signature key refreshes report a gone signer instead of retrying the unchanged key
- draft-cavage-12 signatures include `algorithm="rsa-sha256"`. Misskey (seen on 2026.7.0), and forks sharing its inbox,
  parse signatures with `@peertube/http-signature`, which doesn't support RFC9421 and rejects draft-cavage-12
  signatures without `algorithm`, so both double-knock attempts of signed requests to them got a 401
- Distant actors without a `url` (e.g. Fedify instance actors such as Hackers' Pub's) are stored instead of failing
  with "Profile url can't be blank"
- When signatures are optional, GET/HEAD requests skip signature verification and are served as unsigned requests
  without fetching or storing the signer. Fedify fetches the sender's actor with a signed request to confirm key
  ownership, so failing to fetch Fedify's instance actor made every delivery to it fail with
  "401 The signer and the actor do not match."
- [#36](https://github.com/stadia/federails/issues/36) - Recording a processed activity (e.g. `Announce` / `Like`) of a
  distant object no longer stores that object as a data entity, nor fails with a `NOT NULL` violation on
  `fedipub_activities.entity_id` when it would be invalid, which left the activity unrecorded for de-duplication; only
  already stored entities are used, falling back to the actor
- A stale remote signer is re-fetched and verification retried once, so rotated keys are picked up
- When signature verification is required for a request, signer lookup, key refresh and network errors return 401
  instead of 404/500, and verification failures are logged on every federation endpoint
- draft-cavage-12 `(request-target)` includes the query string
- The WebFinger application actor lookup escapes the local host in its pattern

- `Fedipub::Actor.find_by_account` documented `@return [Fedipub::Actor, nil]` while every failure path raises
  `ActiveRecord::RecordNotFound`. Documentation now matches the RBS signature; same for `Fediverse::Webfinger.fetch_actor`
  and `.fetch_actor_url`.
- Backfill `fedipub_activities.entity_type` on upgrade. The 0.9.0 rename migration only renamed tables and indexes, so
  activities stored before the rename kept `Federails::Actor` / `Federails::Activity` and their `entity` silently
  resolved to `nil`.

## [0.12.1] 2026-12-03

### Fixed

- Fixed incorrect migration version which caused problems in Rails < 8.1

## [0.12.0] 2026-12-03

### Added

- Actor#block! added to support blocking other actors; includes a new `fedipub_blocks` database table and migration. `Like`, 
  `Dislike`, `Follow`, `QuoteRequest` and `Announce` all check for blocks before creating activities, whether locally created
  or received from a remote server, as does `Activity#feed_for`. If you're building feeds another way, you'll need to filter 
  out blocked and blocking actors yourself.

### Changed

- [**BREAKING**] Fedipub::Rails::Client and related code has been removed, and moved to a new gem, 
  [fedipub-frontend](https://gitlab.com/fedipub/fedipub-frontend). See the migration guide for instructions on 
  what you will need to change if you're using it.

### Fixed

- Process incoming `QuoteRequest` activities received in inboxes: their payload has string keys, so the actor was never found
- Don't deliver activities received from distant actors (e.g. stored `QuoteRequest` activities) to inboxes
- Quote approval stamps reference the quoting post by its id when the `QuoteRequest` embeds it as `instrument`
- A dynamic quote policy returning `nil` allows nobody, instead of advertising the policy's `Proc` itself
- The approval stamp JSON-LD context defines `QuoteAuthorization`, the type of the stamps it serves
- `Accept` / `Reject` responses to a `QuoteRequest` refer to the request by the id its server gave it, instead of a local URL
  - New migration: `add_federated_url_to_fedipub_activities` stores the id of activities received from distant actors

## [0.11.2] 2026-11-23

### Fixed

- Include a valid profile URL for application actor
- Don't verify signatures for application actor requests (avoids infinite request loop)
- Fix incorrect error handling in collection fetch

## [0.11.1] 2026-11-19

### Fixed

- Fix incorrect `interactionPolicy` structure in JSON responses

## [0.11.0] 2026-11-19

### Added

- Enable quoting of posts created by Fedipub apps (FEP-044f)
  - Including `Fedipub::Concerns::HasInteractionPolicy` in a DataEntity enables quote controls.
  - QuoteRequest activities are processed, and QuoteAuthorization approval stamps are
    created if the request is accepted.
- Added shared inbox endpoint to receive messages addressed to multiple actors.
- Automatically deliver to remote shared inboxes if available, to reduce traffic.

### Changed

- [**BREAKING**] Renamed Fedipub::Server and Fedipub::Client namespaces to Fedipub::Rails::Server
  and Fedipub::Rails::Client. Copied view files may need moving to `rails` subfolders to match.
- [**BREAKING**] Moved some concerns from the `Fedipub` namespace to `Fedipub::Concerns`. If
  you include any directly, you may need to update your code to add the extra namespace.
- [**BREAKING**] Moved all error classes into a new `Fedipub:Errors` namespace. If you catch any
  in your own code, you may need to update the names.
- [**BREAKING**] Refactored & improved JSON-LD context management. If you created any contexts using
  `Fedipub::Utils::Context.generate(additional: [...])` in your code, you should replace it with
  `Fedipub::Utils::Context.new.merge!([...]).data`
- Decoupled logging via new `Fedipub.logger` method. Logs to stdout by default in non-Rails usage,
  and in Rails apps automatically delegates to `Rails.logger`.
- Ensure preloaded vocabularies work with both HTTP and HTTPS URLs.

### Fixed

- Require `json` gem v2 because of context parsing error when using v3.

### Maintenance

- Refactored FEP-844e feature list
- Refactored activity handlers into separate service classes
- Preload ActivityPub miscellany JSON-LD schema

## [0.10.0] 2026-09-22

### Added

- Sign outgoing POST and GET requests with RFC9421 signatures and fall back to draft-cavage-12 sig on failure
- Verify signatures on all incoming requests, if they are signed; RFC9421 is checked first, then draft-cavage-12
- Advertise RFC9421 support via `Accept-Signature` header
- Automatically create application actor to represent the server and sign outgoing GET requests
- Discover application actor via webfinger (FEP-d556) and nodeinfo (FEP-2677)
- Advertise capabilities via application actor (FEP-844e)
- RFC9421 uses the `rsa-v1_5-sha256` key algorithm; others will be supported in future

### Changed

- Set "Fedipub/{version}" as the default user agent
- Change default Accept header in HTTP requests to proper ActivityPub content types
- Actor following/follower URLs are now optional - application actors often don't have them

### Maintenance

- CI is now interruptible on failure
- Update rubocop annotation syntax
- Refactor HTTP signature code

## [0.9.0] 2026-08-06

Renamed project from "Federails" to "Fedipub". See the migration guide for instructions on how to update your code.

### Added

- Shared inbox endpoint (`POST /federation/inbox`) for server-level activity delivery
- Actors now advertise `endpoints.sharedInbox` in their ActivityPub document
- Outgoing delivery prefers remote actor's shared inbox when available
- New migration: `add_shared_inbox_url_to_federails_actors`
- Announce (boost/RT), like or dislike `Fedipub::DataEntity` and `Fedipub::Actor` objects using new `announce!`, `like!` and `dislike!` methods.
- Reverse any `Fedipub::Activity` by calling `undo!` to create an Undo activity addressed in the same way.
- Set `results` and `instrument` fields for outgoing `Fedipub::Activity` objects.
- Reduce schema lookups to W3C security vocabulary by preloading context.
- Drop support for Ruby 3.1 and 3.2
- Add support for Ruby 4.0
- Add support for Rails 8.1

### Changed

- [**BREAKING**] `accept!` now requires a `follow_activity:` keyword argument. Pass the originating `Fedipub::Activity` record;
  omitting it or passing `nil` explicitly raises `ArgumentError`.
- `after_followed` callbacks now receive a `follow_activity:` keyword argument alongside the existing `follow`
  positional argument. The legacy single-argument signature is still supported via a deprecation-level log message.
- **Callback transaction scope**: `after_follow_accepted` callbacks are dispatched by the `after_update` hook, which
  runs **inside** the `accept!` database transaction. Avoid long-running work, external HTTP calls (outside of
  ActiveJob), or non-idempotent side-effects inside these callbacks — they hold the transaction open and cannot be
  rolled back if a subsequent DB step fails.
- Extracted Follow/Accept/Reject/Undo-Follow inbox handling into `Fediverse::Inbox::FollowHandler` and
  Delete/Undo-Delete handling into `Fediverse::Inbox::DeleteHandler`; registry-based dispatch behavior stays unchanged.

## [0.8.0] 2026-03-25

### Added

- Set custom metadata for nodeinfo response using `Federails::Configuration.nodeinfo_metadata`, providing a hash or
  a Proc that will return a hash when required.
- Hosts:
  - Added `Federails::Host` model to store remote hosts information
- Configuration:
  - Added `remote_entities_cache_duration` option to define the cache duration in seconds for a remote entity
    to be considered outdated. Only used for `Federails::Host` for now
  - Added `job_queue` option to allow specifying a queue name. Unless otherwise specified, the `default` queue is
    used.
- Actors:
  - Create/update host when created
- Collections:
  - Add `Fediverse::Collection::PUBLIC` constant to refer to the activitystreams public collection URI
  - Fetch collections and load contents
- Rake tasks:
  - Added `federails:sync_hosts` to update/complete the list of known hosts
- Testing:
  - Added `guard` for continuous testing in development

### Removed

- Dropped support for end of life Ruby on Rails 7.1. It _may_ still work, we don't test it anymore

### Fixed

- Server:
  - Notes now support extra JSON-LD @context provided in `custom`.
  - Nodeinfo software name format now conforms to spec.
  - Fixed JSON serialization bug on MySQL/MariaDB.
  - Fixed Collection response structures.
  - Fix error when data entity doesn't have configured or default filter methods.
- Tasks:
  - Replace factory names in `federails:copy_factories`

## [0.7.0] 2025-05-10

### Added

- Generators:
  - `rails generate federails:copy_factories` copies FactoryBot factories in 'spec/factories', with `federails_` prefix
  - `rails generate federails:copy_client_policies` copies Pundit policies in 'app/policies/federails'
- Actors:
  - added `sync!` method to update distant actors: `Actor.find(1).sync!`
  - added `on_federails_undelete_requested` callback
  - restore actor when `on_federails_undelete_requested` is triggered
- DataEntity:
  - added `federails_sync!` method to update distant content: `Articles.find(1).federails_sync!`
  - added `on_federails_undelete_requested` callback
- Inboxes:
  - dispatch `on_federails_undelete_requested` when receiving an `Undo` activity on a `Delete` one
- Client:
  - Added a field with actor's "at address" to copy in another instance
- Utils:
  - Added `Federails::Utils::JsonRequest` module to replace many similar methods in `Fediverse::Webfinger` and
    `Fediverse::Request`
- Fediverse:
  - Added `Fediverse::NodeInfo` to retrieve nodeinfo data

### Changed

- Actors:
  - `entity` relation is now kept when actor is tombstoned with an existing entity
  - `at_address` now have a `prefix` argument to change the address prefix. Defaults to `@` for compatibility.
- `Fediverse::Request`: class is not instantiable anymore

### Removed

- `Fediverse::Request.get` has been removed.

### Fixed

- Do not create actor when fetching new remote objects
- Added missing condition on DataEntity's `after_update` hook
- Client:
  - Don't fail in `follower` partial when user is not signed-in
  - Require `uri` parameter in new following action
  - Strip parameter value when searching for actors
  - Improve some strings in views
- Server:
  - Fix nodeinfo scheme in schema URL

## [0.6.2] 2025-04-18

### Fixed

- Prevent overwriting actor's entity when updating with `ActorUpdater`
- ActorEntity: Don't try to tombstone nonexistent actors

## [0.6.1] 2025-04-09

### Fixed

- Actors: don't use entity attributes if there isn't one available

## [0.6.0] 2025-04-07

### Added

- `Federails::Configuration#open_registrations` now supports a proc in addition to booleans.
- `Federails::Actor` now stores the actor's type (`actor_type`)
- `Federails::Maintenance::ActorsUpdater` was added to update distant actors
- Rake task `federails:sync_actors` was added to update distant actors from CLI
- Added support for `Delete` activities on:
  - `Actor`: soft-deletes the actor; returns 410 _gone_ responses on webfinger and Actor's `show` view
  - `Following`: destroys the following
  - `DataEntity`: triggers a hook so implementers can do what they want. Soft-deletions are also supported.

### Changed

- Renamed `Fediverse::Inbox#handle_accept_request` private method to `handle_accept_follow_request`
- Renamed `Fediverse::Inbox#handle_undo_request` private method to `handle_undo_follow_request`

### Fixed

- `sleeping_king_studios-yard` repository has been renamed to `sleeping_king_studios-docs`. A gem has been released
- [#25](https://gitlab.com/fedipub/federails/-/issues/25) - `Actor#local?` now resolves with a new `local` flag
  on `Actor`, so it is now reliable.
- Distant actors can now have local entities. Override `create_federails_actor_as_local?` in your models to determine
  if associated actor is local or not (defaults to `true`)
- Stop creating Activities when receiving distant following requests

### Maintenance

- CI now runs against multiple Ruby versions
- CI now runs against multiple Rails versions

## [0.5.0] 2025-01-22

### Added

- `Federails::Actor`: Add `.distant` scope to select distant actors
- `Federails::Request`: Add `.dereference` method to... dereference an object
- New feature: Federated entities. This allows model configuration to ease the process of creating Fediverse entities
  from local content, and database entries from Fediverse content. When configured:
  - "Create" activities will be created on data creation
  - Incoming "Create" activities will be dispatched on supported models to create data locally
  - "Update" activities will be created on data update
  - Incoming "Update" activities will be dispatched on supported models to update (or create if missing) data locally
  - Ability to support the same Fediverse type with multiple models (note: only one model finally handles the object,
    check documentation for more)
- Data transformer for Notes: `Federails::DataTransformer::Note`, to ease transforming local data to Fediverse Notes
- Server: new "published" controller to render published `Federails::DataEntity` as federated object. This controller
  will answer to the `federated_url` generated for local content.
- New helper module with methods to find local data from an ActivityPub object: `Federails::Utils::Object`:
  - `find_or_initialize(object_or_id)` returns nil when object is not found remotely
  - `find_or_initialize!(object_or_id)` raises an error when object is not found remotely
  - `find_or_create!(object_or_id)` raises an error when object is not found remotely
  - `timestamp_attributes(hash)` returns hash with `created_at`/`updated_at` attributes from the ActivityPub object

## [0.4.0] 2024-12-02

As we're still in a kind of early development, some changes to Federails internals are listed.

### Added

- Added `Federails.actor_entity(class_or_instance)` method which returns the configuration

### Changed

- Methods included in `Federails::Entity` are renamed with `federails` in them to avoid confusion and make projects with _actors_ able to use the gem
- [**BREAKING**] Concern `Federails::Entity` has been renamed to `Federails::ActorEntity`
- Internal method `Federails::Configuration.register_entity` has been renamed to `Federails::Configuration.register_actor_class`.
- [**BREAKING**] Configuration key `Federails::Configuration.entity_types` has been renamed to `Federails::Configuration.actor_types`

## [0.3.0] 2024-11-23

### Added

- Base controller for client controllers can be specified to something different from `ActionController::Base` with the
  `base_client_controller` option
- New generator: `federails:copy_client_views`, that copies all the client views in `app/views/federails/client` for override
- Added `auto_create_actors` option for `acts_as_federails_actor` method to disable automatic actor creation.
- Added helper method `Federails.actor_entity?` to check if a given class/instance may have associated actors
- Dynamic dispatch of activities with `after_activity_received` (e.g.: `after_activity_received 'Create', 'Note', :create_note`)
- Ability to add custom data to actor responses
- Handle URI-only objects in dynamic dispatch

### Changed

- Client: reworked the views:
  - Extracted some sections in reusable partials
  - Improved listings with no entries
  - Improved conditional display for some sections
  - Handled the case where the current user does not have an associated actor
  - Handled the case where the current user's class is not configured with `acts_as_federails_actor`

### Removed

- As actors' subject is a polymorphic relation, these Federails configuration options were removed: `user_class`,
  `user_table`, `user_profile_url_method`, `user_name_field` and `user_username_field`
- `acts_as_federails_actor` is not automatically called when `Federails::Entity` concern is included in models.

### Fixed

- Client controllers: enforce authorization calls on controller actions
- Server controllers: enforce authorization calls on controller actions
- Mime types: Don't consider "application/json" as "application/ld+json"

## [0.2.0] 2024-10-13 - Sign messages, handle signed messages and remote following

### Added

- Actors now automatically generate RSA keypairs as required, and public keys are stored for remote actors.
- Added support for remote following in webfinger responses and client UI
- Outgoing activities are signed using the actor's RSA key.

## [0.1.0] 2024-09-04

As we're still in early development, don't forget to check the readme and possible configuration in `lib/federails/configuration.rb`.
As always, feedback and propositions are welcome.

### Changed

- Actors subject is now polymorphic
- Some client and server routes can be made optional

### Added

- [Pundit](https://github.com/varvet/pundit/) is now used to validate access to actions

#### Project

- Add MIT license
- Configure Gitlab CI

#### Gems

- Add Rubocop and plugins
- Add and configure RSpec
- Add and configure FactoryBot
- Add JSON-LD and JSON-LD-Preloaded

#### Dummy app

- Add and configure Devise
- Create dummy page and layout
- Create seeds

### Fixed

A lot of small fixes were made in different areas of the library.

## [0.0.1]

Creation of an empty engine
