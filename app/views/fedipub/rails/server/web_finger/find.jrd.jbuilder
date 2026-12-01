json.subject params[:resource]

links = [
  # Federation actor URL
  {
    rel:  'self',
    type: Mime[:activitypub].to_s,
    href: @actor.federated_url,
  },
]

if @actor.application_actor?
  links << {
    rel:  'https://www.w3.org/ns/activitystreams#Service',
    type: Mime[:activitypub].to_s,
    href: @actor.federated_url,
  }
end

# User profile URL if configured
# TODO: Add a profile controller/action in dummy to test this
if @actor.profile_url
  links.push rel:  'https://webfinger.net/rel/profile-page',
             type: 'text/html',
             href: @actor.profile_url
end

if (url = remote_follow_url)
  # Remote following
  links.push rel:      'http://ostatus.org/schema/1.0/subscribe',
             template: "#{url}?uri={uri}"
end

json.links links
