context = Fedipub::Utils::Context.new.merge!(Fedipub::ApprovalStamp::JSONLD_CONTEXT)
context.to_jbuilder(json)

json.type @approval_stamp.approval_type
json.id @approval_stamp.federated_url
json.attributedTo @approval_stamp.fedipub_actor.federated_url
json.interactingObject @approval_stamp.interacting_object_url
json.interactionTarget @approval_stamp.interaction_target.federated_url
