json.set! '@context', [
  'https://www.w3.org/ns/activitystreams',
  {
    ApprovalStamp:     'https://w3id.org/fep/044f#ApprovalStamp',
    gts:               'https://gotosocial.org/ns#',
    interactingObject: {
      '@id':   'gts:interactingObject',
      '@type': '@id',
    },
    interactionTarget: {
      '@id':   'gts:interactionTarget',
      '@type': '@id',
    },
  },
]
json.type @approval_stamp.approval_type
json.id Fedipub::Engine.routes.url_helpers.server_approval_stamp_url(@approval_stamp)
json.attributedTo @approval_stamp.fedipub_actor.federated_url
json.interactingObject @approval_stamp.interacting_object_url
json.interactionTarget @approval_stamp.interaction_target.federated_url
