actor_data = actor.entity&.to_activitypub_object || {}

context = Fedipub::Utils::Context.new
context.merge! 'https://w3id.org/security/v1'
context.merge! actor_data.delete(:@context)
context.to_jbuilder(json)

json.id actor.federated_url
json.name actor.name
json.type actor.actor_type
json.preferredUsername actor.username
json.inbox actor.inbox_url
json.outbox actor.outbox_url
json.endpoints do
  json.sharedInbox server_shared_inbox_url
end
json.followers actor.followers_url
json.following actor.followings_url
json.url actor.application_actor? ? actor.federated_url : actor.profile_url
if actor.public_key
  json.publicKey do
    json.id actor.key_id
    json.owner actor.federated_url
    json.publicKeyPem actor.public_key
  end
end
json.merge! actor_data

# FEP-844e capability discovery
if actor.application_actor?
  json.implements(Fedipub::FEATURES.map { |href, name| { 'href' => href, 'name' => name } })
else
  json.generator Fedipub::Actor.application_actor.federated_url
end
