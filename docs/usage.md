---
title: Usage
nav_order: 10
---

# Installation

Add this line to your application's Gemfile:

```ruby
gem "fedipub"
```

And then execute:

```bash
$ bundle
```

## Configuration

### Generate configuration files

```sh
bundle exec rails generate fedipub:install
```

It creates an initializer and a configuration file:
- `config/initializers/fedipub.rb`
- `config/fedipub.yml`

By default, Fedipub is configured using `config_from` method, that loads the appropriate YAML file, but you may want
to configure it differently:

```rb
# config/initializers/fedipub.rb
Fedipub.configure do |config|
  config.host = 'localhost'
  # ...
end
```

For now, refer to [the source code](https://gitlab.com/fedipub/fedipub/-/blob/main/lib/fedipub/configuration.rb) 
for the full list of options.

### Copy the migrations

```sh
bundle exec rails fedipub:install:migrations
```

Review the changes and apply them.

## Routes

Mount the engine on `/`: routes to `/.well-known/*` and `/nodeinfo/*` must be at the root of the site.
Fedipub routes are then available under the configured path (`routes_path`):

```rb
# config/routes.rb
mount Fedipub::Engine => '/'
```

With `routes_path = 'federation'`, routes will be:

```txt
/.well-known/webfinger(.:format)
/.well-known/host-meta(.:format)
/.well-known/nodeinfo(.:format)
/nodeinfo/2.0(.:format)
/federation/actors/:id/followers(.:format)
/federation/actors/:id/following(.:format)
/federation/actors/:actor_id/outbox(.:format)
/federation/actors/:actor_id/inbox(.:format)
/federation/actors/:actor_id/activities/:id(.:format)
/federation/actors/:actor_id/followings/:id(.:format)
/federation/actors/:actor_id/notes/:id(.:format)
/federation/actors/:id(.:format)
/federation/published/:publishable_type/:id(.:format)
...
```

Some routes can be disabled in configuration if you don't want to expose particular features:

```rb
Fedipub.configure do |config|
  # Disable routing for .well-known and nodeinfo
  config.enable_discovery = false

  # Disable web client UI routes
  config.client_routes_path = nil
end
```
## Fedipub client

To get started, you can use the Fedipub client: routes and views to list actors, follow them, list activities, etc...

To enable the routes, set the `config.client_routes_path` to something so they can be mounted in your application.

Doing so may break some links in your layout when rendering the client views: you will need to prefix all calls to
your app's url helpers with `main_app`:

```html.erb
<%= link_to 'Users', main_app.users_url %>
```

You can override the views like with any other engine. We provide a rake task to copy them all so you can easily
override what you want:

```sh
rails generate fedipub:copy_client_views
```

### Disabling/not using the client

To disable the client, set `client_routes_path` to `nil`.

Disabling the client will break some of the Fedipub features, as Fedipub _needs_ some of the client routes to
generate URLS. You will need provide the routes yourself:

#### Remote following

By default, remote follow requests (where you press a follow button on another server and get redirected home to
complete the follow) will use the built-in client paths. If you're not using the client, or want to provide your own
user interface, you can set the path like this, assuming that `new_follow_url` is a valid route in your app. A `uri`
query parameter template will be automatically appended, you don't need to specify that.

```rb
Fedipub.configure do |config|
  config.remote_follow_url_method = :new_follow_url
end
```

This _GET_ route _should_ render a page allowing to follow the actor passed as `uri` parameter.

In the client (`app/controllers/fedipub/rails/client/followings_controller.rb#new`), we use a page that allows signed-in
actor to find another actor and follow it. In the Fedipub client implementation, we fetch the actor, save it locally
and redirect to a page that displays it, with the "Follow" button, but you can do whatever you want, as long as the user
has ability to follow the actor in the end.


## Migrations

Copy the migrations:

```sh
bundle exec rails fedipub:install:migrations
```

## User model

In the ActivityPub world, we refer to _actors_ to represent the thing that publishes or subscribe to _other actors_.

Fedipub provides a concern to include in your "user" model or whatever will publish data:

```rb
# app/models/user.rb

class User < ApplicationRecord
  # Include the concern here:
  include Fedipub::ActorEntity

  # Configure field names
  acts_as_fedipub_actor username_field: :username, name_field: :name, profile_url_method: :user_url
end
```

This concern automatically create a `Fedipub::Actor` after a user creation, as well as the `actor` reference. When adding it to
an existing model with existing data, you will need to generate the corresponding actors yourself in a migration.

Usage example:

```rb
actor = User.find(1).fedipub_actor

actor.inbox
actor.outbox
actor.followers
actor.following
#...
```

## Data models

To ease the work of publishing data to the Fediverse and saving content from it, Fedipub provides a concern to include
in the data models:


```rb
class Note < ApplicationRecord
  include Fedipub::DataEntity
  
  acts_as_fedipub_data

  on_fedipub_delete_requested -> { Fedipub.logger.info { 'Deletion requested' } }
end
```

For options, pre-requisites, etc..., refer to the documentation of `Fedipub::DataEntity.acts_as_fedipub_data`.

You can check the "Examples" for implementation samples 

You also can check the `Post` and `Comment` models from the `dummy` app (in source code: `spec/dummy`): they are both 
configured to handle Note and transform them as Post/Comment.

### Destroying entities

`DataEntity` concern uses the `after_destroy` hook to send `Delete` activities to the Fediverse. 

Incoming `Delete` activities will trigger the custom `on_fedipub_delete_requested` hook, and **you'll need to implement
the behavior yourself**.

### Support for soft-delete

If your model supports soft-delete, you can pass the `soft_deleted_method` and `soft_delete_date_method` parameters to
`acts_as_fedipub_data`. If you do so, requests made to fetch a soft-deleted entity will result into a nice `Tombstone`
ActivityPub object and a 410 _gone_ status, instead of a 404 error.

You also will need to call `create_fedipub_activity 'Delete'` in your soft-deletion process.

```rb
# Assume soft-deletion is made by filling `deleted_at` attribute
class Note < ApplicationRecord
  include Fedipub::DataEntity

  acts_as_fedipub_data handles: 'Note',
                         #...
                         soft_deleted_method: :deleted?,
                         soft_delete_date_method: :deleted_at

  on_fedipub_delete_requested :soft_delete!
  
  def deleted?
    deleted_at.present?
  end

  def soft_delete!
    update! deleted_at: Time.current
    
    # Manually create the delete activity for locally-created entities only
    create_fedipub_activity 'Delete' if local_fedipub_entity?
  end
end
```

### Quote posts

Fedipub supports consent-respecting quote posts using the [FEP-044f standard](https://codeberg.org/fediverse/fep/src/branch/main/fep/044f/fep-044f.md).

If you have a Fedipub::DataEntity, you can enable quoting of that object by including the Fedipub::HasInteraction concern. Quoting objects is disallowed 
unless you specify a policy using `manually_approve_quotes_from` and `automatically_approve_quotes_from`.

```ruby
class Note < ApplicationRecord
  include Fedipub::DataEntity
  include Fedipub::HasInteractionPolicy

  acts_as_fedipub_data handles: 'Note' # etc

  # Set manual and automatic approval lists either statically ...
  manually_approve_quotes_from Fedipub::Collection::PUBLIC
  # ... or dynamically based on whatever conditions or objects you want - in this case, people 
  # who follow or are followed by the actor
  automatically_approve_quotes_from ->(obj) { [obj.fedipub_actor.followers_url, obj.fedipub_actor.followings_url] }
  
  # Implement on_new_quote_request in your object to react to requests
  # In future, this will only be activities requiring manual approval, 
  # but for now it's everything.
  def on_new_quote_request(activity)
    # you can accept...
    activity.accept_quote_request!
    # ... or reject
    activity.reject_quote_request!
  end
```

Note that the interaction policy you specify is advisory, it can't provide any guarantees of what other applications will do.
Most Fediverse apps implement and respect this specification, but there's no *guarantee*.

## Using the Fedipub client

Fedipub comes with a client, enabled by default, that provides basic views to display and interact with Fedipub data,
accessible on `/app` by default (changeable with the configuration option `client_routes_path`)

If it's a good starting point, it might be disabled once you made your own integration by setting `client_routes_path`
to a `nil` value.

If you want to override the client's views, copy them in your application:

```sh
rails generate fedipub:copy_client_views
```
