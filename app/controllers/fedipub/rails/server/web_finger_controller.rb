# rbs_inline: enabled

require 'fediverse/webfinger'

module Fedipub
  module Rails
    module Server
      class WebFingerController < Fedipub::Rails::ServerController
        def find
          skip_authorization

          case resource = params.require(:resource)
          when %r{^https?://#{Regexp.escape(Fedipub::Utils::Host.localhost)}/?$}
            @actor = Fedipub::Actor.application_actor
          when %r{^https?://.+}
            @actor = Fedipub::Actor.find_by_federation_url!(resource)
          when /^acct:.+/
            @actor = Fedipub::Actor.find_local_by_username(username)
            raise Fedipub::Errors::TombstonedError if @actor&.tombstoned?
          end
          raise ActiveRecord::RecordNotFound if @actor.nil?

          render_serialized(
            Fedipub::Server::WebFingerResource,
            Fedipub::Server::WebFingerPayload.new(
              subject:           resource,
              self_href:         @actor.federated_url,
              service_href:      (@actor.federated_url if @actor.application_actor?),
              profile_href:      @actor.profile_url,
              remote_follow_url: remote_follow_url
            ),
            content_type: Mime[:jrd]
          )
        end

        def host_meta
          skip_authorization

          render formats: [:xrd]
        end

        # TODO: complete missing endpoints

        private

        def username
          return @username if instance_variable_defined? :@username

          account = Fediverse::Webfinger.split_account params.require(:resource)
          # Fail early if user don't _seems_ local
          raise ActiveRecord::RecordNotFound unless account && Fediverse::Webfinger.local_user?(account)

          @username = account[:username]
        end
      end
    end
  end
end
