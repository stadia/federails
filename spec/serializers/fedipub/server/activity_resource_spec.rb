require 'rails_helper'

RSpec.describe Fedipub::Server::ActivityResource do
  let(:local_actor) { FactoryBot.create :local_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  def render_activity(activity, params: {})
    described_class.new(activity, params: params).serializable_hash.deep_stringify_keys
  end

  context 'when rendering a Follow activity' do
    let(:follow) { FactoryBot.create :following, actor: local_actor, target_actor: distant_actor }
    let(:json_result) { render_activity(follow.follow_activity) }

    it 'has an id' do
      expect(json_result['id']).to eq "http://localhost/federation/actors/#{local_actor.uuid}/activities/#{follow.follow_activity.uuid}"
    end

    it 'has Follow type' do
      expect(json_result['type']).to eq 'Follow'
    end

    it 'references actor by URL' do
      expect(json_result['actor']).to eq local_actor.federated_url
    end

    it 'references target actor by URL' do
      expect(json_result['object']).to eq distant_actor.federated_url
    end

    it 'is addressed only to the target actor' do
      expect(json_result['to']).to eq [distant_actor.federated_url]
    end

    it 'is not cced to anyone else' do
      expect(json_result).not_to have_key 'cc'
    end
  end

  context 'when rendering an Undo activity' do
    let(:follow) { FactoryBot.create :following, actor: local_actor, target_actor: distant_actor }
    let(:undo) do
      follow.destroy
      Fedipub::Activity.find_by action: 'Undo'
    end
    let(:json_result) { render_activity(undo) }

    it 'has Undo type' do
      expect(json_result['type']).to eq('Undo').and(eq(undo.action))
    end

    it 'references actor by URL' do
      expect(json_result['actor']).to eq follow.actor.federated_url
    end

    it 'references includes original Follow as object' do
      uuid = follow.follow_activity.uuid
      expect(json_result.dig('object', 'id')).to eq "http://localhost/federation/actors/#{local_actor.uuid}/activities/#{uuid}"
    end

    it 'is addressed only to the followed actor' do
      expect(json_result['to']).to eq [distant_actor.federated_url]
    end

    it 'is not cced to anyone else' do
      expect(json_result).not_to have_key 'cc'
    end
  end

  context 'when rendering an Accept activity' do
    let(:follow) { FactoryBot.create :following, actor: local_actor, target_actor: distant_actor }
    let(:original_follow) { follow.follow_activity }
    let(:accept) do
      follow.accept!(follow_activity: original_follow)
      Fedipub::Activity.find_by action: 'Accept'
    end
    let(:json_result) { render_activity(accept) }

    it 'has Accept type' do
      expect(json_result['type']).to eq('Accept').and(eq(accept.action))
    end

    it 'is performed by the target actor' do
      expect(json_result['actor']).to eq follow.target_actor.federated_url
    end

    it 'references includes original Follow as object' do
      # Accept.object now references the original Follow activity inline for proper ActivityPub interoperability
      expect(json_result['object']).to be_a(Hash)
      expect(json_result['object']['type']).to eq 'Follow'
      expect(json_result['object']['id']).to eq "http://localhost/federation/actors/#{local_actor.uuid}/activities/#{original_follow.uuid}"
    end

    it 'is addressed only to the original actor' do
      expect(json_result['to']).to eq [local_actor.federated_url]
    end

    it 'is not cced to anyone else' do
      expect(json_result).not_to have_key 'cc'
    end
  end

  context 'when rendering an Accept of a distant QuoteRequest' do
    let(:quote_request) do
      Fedipub::Activity.create! actor: distant_actor, action: 'QuoteRequest', entity: local_actor,
                                federated_url: 'https://example.com/users/bob/statuses/1/quote'
    end
    let(:accept) do
      Fedipub::Activity.create!(actor: local_actor, action: 'Accept', entity: quote_request, to: [distant_actor.federated_url])
    end
    let(:json_result) { render_activity(accept) }

    it 'refers to the QuoteRequest by the id its server gave it' do
      expect(json_result.dig('object', 'id')).to eq 'https://example.com/users/bob/statuses/1/quote'
    end
  end

  context 'when rendering a Like activity' do
    let(:post) { FactoryBot.create :post, :distant }
    let(:activity) do
      FactoryBot.create(
        :activity,
        actor:  local_actor,
        entity: post,
        action: 'Like',
        to:     [post.fedipub_actor.federated_url],
        cc:     []
      )
    end
    let(:json_result) { render_activity(activity) }

    it 'serializes the liked object as its URI' do
      expect(json_result['object']).to eq post.federated_url
    end
  end

  context 'when rendering an Undo of a Like activity' do
    let(:post) { FactoryBot.create :post, :distant }
    let(:like_activity) do
      FactoryBot.create(
        :activity,
        actor:  local_actor,
        entity: post,
        action: 'Like',
        to:     [post.fedipub_actor.federated_url],
        cc:     []
      )
    end
    let(:undo_activity) do
      FactoryBot.create(
        :activity,
        actor:  local_actor,
        entity: like_activity,
        action: 'Undo',
        to:     [post.fedipub_actor.federated_url],
        cc:     []
      )
    end
    let(:json_result) { render_activity(undo_activity) }

    it 'keeps the nested Like object as the original URI' do
      expect(json_result.dig('object', 'object')).to eq post.federated_url
    end
  end

  context 'when rendering a public Create activity' do
    let!(:activity) { FactoryBot.create :activity, :create, entity: local_actor }
    let(:json_result) { render_activity(activity) }

    it 'has an id' do
      expect(json_result['id']).to eq "http://localhost/federation/actors/#{activity.actor.uuid}/activities/#{activity.uuid}"
    end

    it 'is addressed to the public collection' do
      expect(json_result['to']).to include Fediverse::Collection::PUBLIC
    end

    it "is cced to the actor's followers" do
      expect(json_result['cc']).to include "http://localhost/federation/actors/#{activity.actor.uuid}/followers"
    end

    it "is cced to the entity's followers if local" do
      expect(json_result['cc']).to include "http://localhost/federation/actors/#{local_actor.uuid}/followers"
    end
  end

  context 'when rendering a Create activity for an entity with an interaction policy' do
    let(:comment) { FactoryBot.create :comment }
    let(:activity) { FactoryBot.create :activity, :create, actor: comment.fedipub_actor, entity: comment }
    let(:json_result) { render_activity(activity) }

    it 'embeds the interaction policy in the object' do
      expect(json_result.dig('object', 'interactionPolicy')).to eq({ 'canQuote' => { 'automaticApproval' => [Fediverse::Collection::PUBLIC] } })
    end

    it 'preserves the object and interaction policy terms in a flat JSON-LD context' do
      expect(json_result.dig('object', '@context')).to match(
        [
          'https://www.w3.org/ns/activitystreams',
          'https://purl.archive.org/miscellany',
          hash_including('Hashtag' => 'as:Hashtag'),
          hash_including('interactionPolicy' => { '@id' => 'gts:interactionPolicy', '@type' => '@id' }),
        ]
      )
    end
  end

  context 'when rendering an Accept of a distant activity' do
    let(:distant_actor) { FactoryBot.create :distant_actor }
    let(:quote_request) do
      Fedipub::Activity.create! actor: distant_actor, action: 'QuoteRequest', entity: local_actor,
                                federated_url: 'https://example.com/users/bob/statuses/1/quote'
    end
    let(:activity) { Fedipub::Activity.create! actor: local_actor, action: 'Accept', entity: quote_request, to: [distant_actor.federated_url] }
    let(:json_result) { render_activity(activity) }

    it 'keeps the distant activity id' do
      expect(json_result.dig('object', 'id')).to eq 'https://example.com/users/bob/statuses/1/quote'
    end
  end

  context 'when rendering an Update activity for an actor' do
    let(:entity) { Fixtures::Classes::FakeUserModel.create!(email: 'before@example.com') }
    let(:activity) do
      entity.update!(email: 'after@example.com')
      Fedipub::Activity.where(action: 'Update').order(:id).last
    end
    let(:json_result) { render_activity(activity) }

    it 'embeds the updated actor object' do
      aggregate_failures do
        expect(json_result['object']).to be_a(Hash)
        expect(json_result.dig('object', 'id')).to eq(entity.fedipub_actor.federated_url)
        expect(json_result.dig('object', 'type')).to eq(entity.fedipub_actor.actor_type)
        expect(json_result.dig('object', 'preferredUsername')).to eq(entity.fedipub_actor.username)
        expect(json_result.dig('object', 'name')).to eq('after@example.com')
      end
    end
  end

  context 'when rendering an activity with audience, bto, and bcc' do
    let!(:activity) do
      FactoryBot.create(
        :activity,
        :create,
        entity:   local_actor,
        audience: ['https://example.com/groups/team'],
        bto:      ['https://example.com/users/private'],
        bcc:      ['https://example.com/users/hidden']
      )
    end
    let(:json_result) { render_activity(activity) }

    it 'includes audience in the serialized activity' do
      expect(json_result['audience']).to eq(['https://example.com/groups/team'])
    end

    it 'does not expose bto' do
      expect(json_result).not_to have_key('bto')
    end

    it 'does not expose bcc' do
      expect(json_result).not_to have_key('bcc')
    end
  end

  context 'when rendering an activity with result and instrument' do
    let!(:activity) do
      FactoryBot.create(
        :activity,
        :create,
        entity:     local_actor,
        result:     ['https://example.com/results/1'],
        instrument: ['https://example.com/instruments/1']
      )
    end
    let(:json_result) { render_activity(activity) }

    it 'includes result in the serialized activity' do
      expect(json_result['result']).to eq(['https://example.com/results/1'])
    end

    it 'includes instrument in the serialized activity' do
      expect(json_result['instrument']).to eq(['https://example.com/instruments/1'])
    end
  end
end
