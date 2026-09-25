context = true unless context == false
Fedipub::Utils::Context.new.to_jbuilder(json) if context

json.id following.federated_url
json.type 'Follow'
json.actor following.actor.federated_url
json.object following.target_actor.federated_url
