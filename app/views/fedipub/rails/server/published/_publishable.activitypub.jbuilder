context = true unless context == false
interaction_policy = publishable.try(:interaction_policy)
content = publishable.to_activitypub_object

if context
  ctx = Fedipub::Utils::Context.new
  ctx.merge!(interaction_policy.delete('@context') || interaction_policy.delete(:@context)) if interaction_policy
  ctx.merge!(content.delete('@context') || content.delete(:@context))
  ctx.to_jbuilder(json) if context
end

content.each_pair do |key, value|
  json.set! key, value
end

json.id publishable.federated_url
json.actor publishable.fedipub_actor.federated_url
json.to [Fediverse::Collection::PUBLIC]
json.cc [publishable.fedipub_actor.followers_url]
json.interactionPolicy interaction_policy if interaction_policy
