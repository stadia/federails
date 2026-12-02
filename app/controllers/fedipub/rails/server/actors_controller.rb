# rbs_inline: enabled

module Fedipub
  module Rails
    module Server
      class ActorsController < Fedipub::Rails::ServerController
        include Fedipub::Rails::Server::RenderCollections

        # Remote servers must be able to fetch the application actor's key without signing, to verify our signed requests
        # (`only:` would be OR-ed with `if:` when skipping, so the action is checked in the condition)
        skip_before_action :verify_request_signature!, if: :application_actor_show?
        before_action :set_actor, only: [:show, :followers, :following, :liked, :featured, :featured_tags]

        # GET /federation/actors/1
        # GET /federation/actors/1.json
        def show
          status = @actor.tombstoned? ? :gone : :ok
          resource_class = @actor.tombstoned? ? Fedipub::Server::ActorTombstoneResource : Fedipub::Server::ActorResource
          render_serialized(resource_class, @actor, status: status, content_type: Mime[:activitypub])
        end

        # GET /federation/actors/:id/followers
        # GET /federation/actors/:id/followers.json
        def followers
          render_collection(
            collection: @actor.accepted_followers.order(created_at: :desc),
            actor:      @actor,
            url_helper: :followers_server_actor_url
          ) { |items| items.map(&:federated_url) }
        end

        # GET /federation/actors/:id/following
        # GET /federation/actors/:id/following.json
        def following
          render_collection(
            collection: @actor.accepted_follows.order(created_at: :desc),
            actor:      @actor,
            url_helper: :following_server_actor_url
          ) { |items| items.map(&:federated_url) }
        end

        # GET /federation/actors/:id/liked
        def liked
          render_collection(
            collection: Fedipub::Activity.includes(:entity).where(actor: @actor, action: 'Like').order(created_at: :desc),
            actor:      @actor,
            url_helper: :liked_server_actor_url
          ) { |items| items.filter_map { |a| a.entity&.federated_url } }
        end

        # GET /federation/actors/:id/featured
        def featured
          render_collection(
            collection: @actor.featured_items.order(created_at: :desc),
            actor:      @actor,
            url_helper: :featured_server_actor_url
          ) { |items| items.map { |item| { type: 'Note', id: item.federated_url } } }
        end

        # GET /federation/actors/:id/featured_tags
        def featured_tags
          render_collection(
            collection: @actor.featured_tags.order(created_at: :desc),
            actor:      @actor,
            url_helper: :featured_tags_server_actor_url
          ) do |items|
            base_url = Fedipub.configuration.site_host
            items.map { |tag| { type: 'Hashtag', href: "#{base_url}/tags/#{CGI.escape(tag.name)}", name: "##{tag.name}" } }
          end
        end

        private

        def application_actor_show?
          action_name == 'show' && Actor.find_param(params[:id]).application_actor?
        rescue ActiveRecord::RecordNotFound
          false
        end

        # Use callbacks to share common setup or constraints between actions.
        def set_actor
          @actor = Actor.find_param(params[:id])
          authorize @actor, policy_class: Fedipub::Server::ActorPolicy
        end
      end
    end
  end
end
