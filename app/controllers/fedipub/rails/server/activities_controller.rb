require 'fediverse/inbox'

module Fedipub
  module Rails
    module Server
      class ActivitiesController < Fedipub::Rails::ServerController
        include Fedipub::Rails::Server::RenderCollections

        before_action :set_activity, only: [:show]

        # GET /federation/activities
        # GET /federation/actors/1/outbox.json
        def outbox
          authorize Fedipub::Activity, policy_class: Fedipub::Server::ActivityPolicy

          actor            = Actor.find_param(params[:actor_id])
          activities       = policy_scope(Fedipub::Activity, policy_scope_class: Fedipub::Server::ActivityPolicy::Scope).where(actor: actor).order(created_at: :desc)

          render_collection(
            collection: activities.page(params[:page]),
            actor:      actor,
            url_helper: :server_actor_outbox_url
          ) do |builder, items|
            builder.array! items, partial: 'fedipub/rails/server/activities/activity', as: :activity, context: false
          end
        end

        # GET /federation/actors/1/activities/1.json
        def show; end

        # POST /federation/actors/1/inbox and POST /federation/inbox
        def create
          skip_authorization

          payload = payload_from_params
          return head Fedipub::Utils::ResponseCodes::UNPROCESSABLE_CONTENT unless payload

          if Fediverse::Inbox.dispatch_request(payload, actor_id: params[:actor_id])
            head :created
          else
            head Fedipub::Utils::ResponseCodes::UNPROCESSABLE_CONTENT
          end
        end

        private

        # Use callbacks to share common setup or constraints between actions.
        def set_activity
          @activity = Actor.find_param(params[:actor_id]).activities.find_param(params[:id])
          authorize @activity, policy_class: Fedipub::Server::ActivityPolicy
        end

        # Only allow a list of trusted parameters through.
        def activity_params
          params.fetch(:activity, {})
        end

        def payload_from_params
          payload_string = request.body.read
          request.body.rewind if request.body.respond_to? :rewind

          begin
            payload = JSON.parse(payload_string)
          rescue JSON::ParserError
            return
          end

          hash = JSON::LD::API.compact payload, payload['@context']
          validate_payload hash
        end

        def validate_payload(hash)
          return unless hash['@context'] && hash['id'] && hash['type'] && hash['actor'] && hash['object']

          hash
        end
      end
    end
  end
end
