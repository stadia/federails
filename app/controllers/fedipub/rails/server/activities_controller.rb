# rbs_inline: enabled

require 'fediverse/inbox'

module Fedipub
  module Rails
    module Server
      class ActivitiesController < Fedipub::Rails::ServerController
        include Fedipub::Rails::Server::RenderCollections
        include Fedipub::Rails::Server::VerifySignature
        include Fedipub::Rails::Server::InboxPayload

        skip_before_action :verify_request_signature!, only: :create
        before_action :verify_http_signature!, only: :create
        before_action :set_activity, only: [:show]

        # GET /federation/activities
        # GET /federation/actors/1/outbox.json
        def outbox
          authorize Fedipub::Activity, policy_class: Fedipub::Server::ActivityPolicy

          actor      = Actor.find_param(params[:actor_id])
          activities = policy_scope(Fedipub::Activity, policy_scope_class: Fedipub::FedipubPolicy::Scope).where(actor: actor).order(created_at: :desc)

          render_collection(
            collection: activities,
            actor:      actor,
            url_helper: :server_actor_outbox_url
          ) { |items| Fedipub::Server::ActivityResource.new(items, params: { context: false }).serializable_hash }
        end

        # GET /federation/actors/1/activities/1.json
        def show
          render_serialized(Fedipub::Server::ActivityResource, @activity, content_type: Mime[:activitypub])
        end

        # POST /federation/actors/1/inbox
        def create
          skip_authorization

          return head :unsupported_media_type unless supported_inbox_content_type?

          payload = payload_from_params
          return head Fedipub::Utils::ResponseCodes::UNPROCESSABLE_CONTENT unless payload

          log_social_activity_payload(payload)

          return head :unauthorized unless actor_match?(payload)

          result = Fediverse::Inbox.dispatch_request(payload, actor_id: params[:actor_id])
          Fedipub.logger.info { "[Inbox] dispatch_request result: #{result.inspect} for activity #{payload['id']}" }

          case result
          when true
            Fediverse::Inbox.maybe_forward(payload)
            head :created
          when :duplicate
            head :ok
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

        def log_social_activity_payload(payload)
          type = payload['type']
          return unless type.in?(%w[Like Undo])

          Fedipub.logger.info do
            {
              message:      '[Inbox] social activity payload',
              type:         type,
              id:           payload['id'],
              actor:        payload['actor'],
              object:       payload['object'],
              signed_actor: @signed_actor&.federated_url,
              content_type: request.headers['Content-Type'],
            }.inspect
          end
        end
      end
    end
  end
end
