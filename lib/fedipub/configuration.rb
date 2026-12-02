# typed: true
# rbs_inline: enabled

require 'active_support/core_ext/integer/time'
require 'logger'

module Fedipub
  # rubocop:disable Style/ClassVars

  # Stores the Fedipub configuration in a _singleton_.
  module Configuration
    # Application name, used in well-known and nodeinfo endpoints
    mattr_accessor :app_name
    @@app_name = nil

    # Application version, used in well-known and nodeinfo endpoints
    mattr_accessor :app_version
    @@app_version = nil

    # Force https urls in various rendered content (currently in webfinger views)
    mattr_accessor :force_ssl
    @@force_ssl = nil

    # Site hostname
    mattr_reader :site_host
    @@site_host = nil

    # Site port
    mattr_reader :site_port
    @@site_port = nil

    # Whether to enable ".well-known" and "nodeinfo" endpoints
    mattr_accessor :enable_discovery
    @@enable_discovery = true

    # Does the site allow open registrations? (only used for nodeinfo reporting)
    # Can either be a static boolean, or a Proc which will be called to get the state.
    mattr_writer :open_registrations
    @@open_registrations = false

    #: () -> bool
    def self.open_registrations
      @@open_registrations.is_a?(Proc) ? @@open_registrations.call : @@open_registrations
    end

    # Custom metadata for nodeinfo
    # Can either be a static hash, or a Proc which will be called to get the state.
    mattr_writer :nodeinfo_metadata
    @@nodeinfo_metadata = {}

    #: () -> Hash[String, Object]
    def self.nodeinfo_metadata
      @@nodeinfo_metadata.is_a?(Proc) ? @@nodeinfo_metadata.call : @@nodeinfo_metadata
    end

    # Application layout
    mattr_accessor :app_layout
    @@app_layout = nil

    # Logger used by Fedipub internals.
    # Applications can inject their own logger, for example `::Rails.logger`.
    mattr_writer :logger
    @@logger = nil

    #: () -> Logger
    def self.logger
      @@logger ||= ::Logger.new($stdout).tap do |logger|
        logger.progname = 'fedipub'
      end
    end

    # Route path for the federation URLs (to "Fedipub::Rails::Server::*" controllers)
    mattr_accessor :server_routes_path
    @@server_routes_path = :federation

    # Route path for the webapp URLs (to "Fedipub::Rails::Client::*" controllers)
    mattr_accessor :client_routes_path
    @@client_routes_path = :app

    # Default controller to use as base for client controllers
    mattr_accessor :base_client_controller
    @@base_client_controller = 'ActionController::Base'

    # @!method self.remote_follow_url_method
    #
    # Route method for remote-following requests

    # @!method self.remote_follow_url_method=(value)
    #
    # Sets the route method for remote-following requests
    #
    # The route should lead to a page displaying the remote actor and a button to follow it.
    # Remote actor is specified in the `uri` query parameter.
    #
    # Its value defaults to a route of the Fedipub client, so your application will break
    # if you don't use the client routes and don't override this value.
    #
    # @param value [String] Route method name as used in links
    # @example
    #   remote_follow_url_method 'main_app.my_custom_route_helper'
    mattr_accessor :remote_follow_url_method
    @@remote_follow_url_method = 'fedipub.new_client_following_url'

    #: (String?) -> void
    def self.site_host=(value)
      @@site_host = value
      Fedipub::Engine.routes.default_url_options[:host] = value
    end

    #: (Integer?) -> void
    def self.site_port=(value)
      @@site_port = value
      Fedipub::Engine.routes.default_url_options[:port] = value
    end

    # Default amount of seconds to consider that a remote entity could be updated
    #
    # This setting is used for hosts information only, for now.
    mattr_accessor :remote_entities_cache_duration
    @@remote_entities_cache_duration = 1.day

    # Whether to verify HTTP signatures on incoming requests
    mattr_accessor :verify_signatures
    @@verify_signatures = true

    # Job queue name
    mattr_accessor :job_queue
    @@job_queue = :default

    # List of actor types (classes using Fedipub::ActorEntity)
    mattr_reader :actor_types
    @@actor_types = {}

    #: (Class, ?Hash[Symbol, Object]) -> void
    def self.register_actor_class(klass, config = {})
      @@actor_types[klass.name] = config.merge(class: klass)
    end

    # List of data types (classes using Fedipub::DataEntity)
    mattr_reader :data_types
    @@data_types = {}

    #: (Class, ?Hash[Symbol, Object]) -> void
    def self.register_data_type(klass, config = {})
      @@data_types[klass.name] = config.merge(class: klass)
    end
  end
  # rubocop:enable Style/ClassVars
end
