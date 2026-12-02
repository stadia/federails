module Fedipub
  FEATURES = {
    'https://www.w3.org/TR/activitypub/'                                    => 'ActivityPub',
    'https://datatracker.ietf.org/doc/html/rfc7033'                         => 'RFC-7033: WebFinger',
    'https://datatracker.ietf.org/doc/html/rfc9421'                         => 'RFC-9421: HTTP Message Signatures',
    'https://datatracker.ietf.org/doc/html/draft-cavage-http-signatures-12' => 'draft-cavage-http-signatures-12: Signing HTTP Messages',
    'https://w3id.org/fep/044f'                                             => 'FEP-044f: Consent-respecting quote posts',
    'https://w3id.org/fep/2677'                                             => 'FEP-2677: Identifying the Application Actor',
    'https://w3id.org/fep/844e'                                             => 'FEP-844e: Capability discovery',
    'https://w3id.org/fep/d556'                                             => 'FEP-d556: Server-Level Actor Discovery Using WebFinger',
    'https://w3id.org/fep/f1d5'                                             => 'FEP-f1d5: NodeInfo in Fediverse Software',
  }.freeze
end
