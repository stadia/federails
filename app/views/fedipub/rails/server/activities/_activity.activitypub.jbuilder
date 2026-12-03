context = true unless context == false
addressing = true unless addressing == false
Fedipub::Utils::Context.new.to_jbuilder(json) if context

# Activities received from distant actors (e.g. a QuoteRequest nested in an Accept) keep the id their server gave them
remote_id = activity.try(:federated_url).presence unless activity.actor.local?
json.id remote_id || Fedipub::Engine.routes.url_helpers.server_actor_activity_url(activity.actor, activity)
json.type activity.action
json.actor activity.actor.federated_url
if addressing
  json.merge!(
    {
      to: activity.to,
      cc: activity.cc,
    }.compact
  )
end
json.result activity.result if activity.result
json.instrument activity.instrument if activity.instrument

if activity.entity.is_a? Fedipub::Activity
  json.object { json.partial!('fedipub/rails/server/activities/activity', activity: activity.entity, context: false, addressing: false) }
elsif activity.entity.respond_to? :to_activitypub_object
  json.object activity.entity.to_activitypub_object
elsif activity.entity.respond_to? :federated_url
  json.object activity.entity.federated_url
end
