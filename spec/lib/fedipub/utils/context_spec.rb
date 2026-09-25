require 'rails_helper'
require 'fedipub/utils/context'

RSpec.describe Fedipub::Utils::Context do
  it 'generates context with activitypub schema uri by default' do
    expect(described_class.new.data).to eq 'https://www.w3.org/ns/activitystreams'
  end

  it 'merges in new URIs' do
    expect(described_class.new.merge!('https://purl.archive.org/miscellany').data).to eq [
      'https://www.w3.org/ns/activitystreams',
      'https://purl.archive.org/miscellany',
    ]
  end

  it 'adds object data' do
    expect(described_class.new.merge!({ Hashtag: 'as:Hashtag' }).data).to eq([
                                                                               'https://www.w3.org/ns/activitystreams',
                                                                               { Hashtag: 'as:Hashtag' },
                                                                             ])
  end

  it 'merges multiple pieces of object data' do # rubocop:disable RSpec/ExampleLength
    ctx = described_class.new
    ctx.merge!({ Hashtag: 'as:Hashtag' }) # rubocop:disable Performance/RedundantMerge
    ctx.merge!({ # rubocop:disable Performance/RedundantMerge
                 toot:               'http://joinmastodon.org/ns#',
                 attributionDomains: {
                   '@id':   'toot:attributionDomains',
                   '@type': '@id',
                 },
               })
    expect(ctx.data).to eq([
                             'https://www.w3.org/ns/activitystreams',
                             { Hashtag:            'as:Hashtag',
                               toot:               'http://joinmastodon.org/ns#',
                               attributionDomains: {
                                 '@id':   'toot:attributionDomains',
                                 '@type': '@id',
                               } },
                           ])
  end
end
