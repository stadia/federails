# typed: true
# rbs_inline: enabled

require 'alba'
require 'pagy'
require 'pundit'

require 'fedipub/version'
require 'fedipub/features'
require 'fedipub/engine'
require 'fedipub/configuration'
require 'fedipub/errors'
require 'fedipub/utils/object'
require 'fedipub/utils/json_request'
require 'fedipub/utils/actor'
require 'fedipub/utils/response_codes'
require 'fedipub/data_transformer/note'
require 'fedipub/maintenance/actors_updater'
require 'fedipub/maintenance/hosts_updater'

require 'fedipub/concerns/announceable'
require 'fedipub/concerns/application_actor'
require 'fedipub/concerns/handles_delete_requests'
require 'fedipub/concerns/has_interaction_policy'
require 'fedipub/concerns/likeable'
require 'fedipub/concerns/quote_request'

require 'fediverse'

require 'fedipub/concerns/generic_actor_entity'
require 'fedipub/concerns/generic_data_entity'

# rubocop:disable Style/ClassVars

# This module includes classes and methods related to Ruby on Rails: engine configuration, models, controllers, etc.
module Fedipub
  DEFAULT_DATA_FILTER_METHOD = :handle_federated_object? #: Symbol

  mattr_reader :configuration
  @@configuration = Configuration

  class << self
    def configure(&)
      yield @@configuration
    end

    # rubocop:disable Rails/Delegate
    #: () -> Logger
    def logger
      Configuration.logger
    end

    #: (Logger?) -> void
    def logger=(logger)
      Configuration.logger = logger
    end
    # rubocop:enable Rails/Delegate

    #: (Symbol | String) -> void
    def config_from(name) # rubocop:disable Metrics/MethodLength
      config = ::Rails.application.config_for name
      [
        :app_name,
        :app_version,
        :force_ssl,
        :site_host,
        :site_port,
        :enable_discovery,
        :open_registrations,
        :nodeinfo_metadata,
        :app_layout,
        :server_routes_path,
        :client_routes_path,
        :remote_follow_url_method,
        :base_client_controller,
        :remote_entities_cache_duration,
        :job_queue,
      ].each { |key| Configuration.send :"#{key}=", config[key] if config.key?(key) }
    end

    # @return [Boolean] True if the given model is a possible actor
    #
    # @example
    #   puts "Follow #{some_actor.name}" if actor_entity? current_user
    #: (Object) -> bool
    def actor_entity?(class_or_instance)
      Configuration.actor_types.key? class_or_instance_name(class_or_instance)
    end

    # @return [Hash] The configuration for the given actor entity
    #: (Object) -> Hash[Symbol, Object]
    def actor_entity(class_or_instance)
      klass = class_or_instance_name(class_or_instance)
      raise "#{klass} is not a configured actor entity" unless Configuration.actor_types.key?(klass)

      Configuration.actor_types[klass]
    end

    # @return [Boolean] True if the given model is a possible data entity
    #: (Object) -> bool
    def data_entity?(class_or_instance)
      Configuration.data_types.key? class_or_instance_name(class_or_instance)
    end

    # Finds configured data types from ActivityPub type
    #
    # @param type [String] ActivityPub object type, as configured with `:handles`
    # @return [Array] List of data entity configurations
    #
    # @example
    #   data_entity_handlers_for 'Note'
    def data_entity_handlers_for(type)
      Fedipub::Configuration.data_types.select { |_, v| v[:handles] == type }.map(&:last)
    end

    # Finds the configured handler for a given ActivityPub object
    #
    # @param hash [Hash] ActivityPub object hash
    #
    # @return [Hash, nil] Data entity configuration
    def data_entity_handler_for(hash)
      data_entity_handlers_for(hash['type']).find do |handler|
        if handler[:filter_method] || handler[:class].respond_to?(DEFAULT_DATA_FILTER_METHOD)
          handler[:class].send(handler[:filter_method] || DEFAULT_DATA_FILTER_METHOD, hash)
        else
          true
        end
      end
    end

    # Finds configured data type from route path segment
    #
    # @param route_path_segment [Symbol, String] Route path segment, as configured with `:route_path_segment`
    # @return [Hash, nil] Entity configuration
    #
    # @example
    #   data_entity_handled_on :articles
    def data_entity_handled_on(route_path_segment)
      route_path_segment = route_path_segment.to_sym
      Fedipub::Configuration.data_types.find { |_, v| v[:route_path_segment] == route_path_segment }&.last
    end

    # @return [Hash] The configuration for the given data entity
    #: (Object) -> Hash[Symbol, Object]
    def data_entity_configuration(class_or_instance)
      klass = class_or_instance_name(class_or_instance)
      raise "#{klass} is not a configured data entity" unless Configuration.data_types.key?(klass)

      Configuration.data_types[klass]
    end

    private

    # @return [String] Class name of the provided class or instance
    #: (Object) -> String?
    def class_or_instance_name(class_or_instance)
      case class_or_instance
      when String
        class_or_instance
      when Class
        class_or_instance.name
      else
        class_or_instance.class.name
      end
    end
  end
end
# rubocop:enable Style/ClassVars
