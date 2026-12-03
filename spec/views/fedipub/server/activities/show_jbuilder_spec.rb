require 'rails_helper'

RSpec.describe 'fedipub/rails/server/activities/show', type: :view do
  let(:local_actor) { FactoryBot.create :local_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  # enable ServerHelper methods for tests
  helper Fedipub::Rails::ServerHelper

  context 'when rendering a Follow activity' do
    let(:follow) { FactoryBot.create :following, actor: local_actor, target_actor: distant_actor }
    let(:json_result) do
      assign(:activity, follow.follow_activity)
      render
      JSON.parse(rendered)
    end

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
    let(:json_result) do
      assign(:activity, undo)
      render
      JSON.parse(rendered)
    end

    it 'has Undo type' do
      expect(json_result['type']).to eq('Undo').and(eq(undo.action))
    end

    it 'references actor by URL' do
      expect(json_result['actor']).to eq follow.actor.federated_url
    end

    it 'references includes original Follow as object' do
      uuid = follow.follow_activity.uuid
      expect(json_result['object']['id']).to eq "http://localhost/federation/actors/#{local_actor.uuid}/activities/#{uuid}"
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
    let(:accept) do
      follow.accept!
      Fedipub::Activity.find_by action: 'Accept'
    end
    let(:json_result) do
      assign(:activity, accept)
      render
      JSON.parse(rendered)
    end

    it 'has Accept type' do
      expect(json_result['type']).to eq('Accept').and(eq(accept.action))
    end

    it 'is performed by the target actor' do
      expect(json_result['actor']).to eq follow.target_actor.federated_url
    end

    it 'references includes original Follow as object' do
      expect(json_result['object']).to eq "#{local_actor.federated_url}/followings/#{follow.uuid}"
    end

    it 'is addressed only to the original actor' do
      expect(json_result['to']).to eq [local_actor.federated_url]
    end

    it 'is not cced to anyone else' do
      expect(json_result).not_to have_key 'cc'
    end
  end

  context 'when rendering a public Create activity' do
    let!(:activity) { FactoryBot.create :activity, :create, entity: local_actor }
    let(:json_result) do
      assign(:activity, activity)
      render
      JSON.parse(rendered)
    end

    it 'has an id' do
      expect(json_result['id']).to eq "http://localhost/federation/actors/#{activity.actor.uuid}/activities/#{activity.uuid}"
    end

    it 'is addressed to the public collection' do
      expect(json_result['to']).to include Fediverse::Collection::PUBLIC
    end

    it 'is cced to the actor\'s followers' do
      expect(json_result['cc']).to include "http://localhost/federation/actors/#{activity.actor.uuid}/followers"
    end

    it 'is cced to the entity\'s followers if local' do
      expect(json_result['cc']).to include "http://localhost/federation/actors/#{local_actor.uuid}/followers"
    end
  end

  context 'when rendering an Accept of a distant QuoteRequest' do
    let(:quote_request) do
      Fedipub::Activity.create! actor: distant_actor, action: 'QuoteRequest', entity: local_actor,
                                federated_url: 'https://example.com/users/bob/statuses/1/quote'
    end
    let(:json_result) do
      assign(:activity, Fedipub::Activity.create!(actor: local_actor, action: 'Accept', entity: quote_request, to: [distant_actor.federated_url]))
      render
      JSON.parse(rendered)
    end

    it 'refers to the QuoteRequest by the id its server gave it' do
      expect(json_result.dig('object', 'id')).to eq 'https://example.com/users/bob/statuses/1/quote'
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
    let(:json_result) do
      assign(:activity, activity)
      render
      JSON.parse(rendered)
    end

    it 'includes result in the serialized activity' do
      expect(json_result['result']).to eq(['https://example.com/results/1'])
    end

    it 'includes instrument in the serialized activity' do
      expect(json_result['instrument']).to eq(['https://example.com/instruments/1'])
    end
  end
end
