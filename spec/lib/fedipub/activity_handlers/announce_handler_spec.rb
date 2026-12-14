require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::AnnounceHandler do
  describe '.perform' do
    let(:entity) do
      Fixtures::Classes::FakeArticleDataModel.create!(
        user:    FactoryBot.create(:user),
        title:   'A post',
        content: 'body'
      )
    end
    let(:activity) { { 'type' => 'Announce', 'object' => entity.federated_url } }

    it 'dispatches to the data entity hook' do
      allow(Fedipub::Utils::Object).to receive(:find_or_initialize).with(entity.federated_url).and_return(entity)
      allow(entity).to receive(:run_callbacks).with(:on_fedipub_announce_received).and_yield

      expect(described_class.perform(activity)).to be true
      expect(entity).to have_received(:run_callbacks).with(:on_fedipub_announce_received)
    end

    it 'skips the data entity hook when its owner blocks the actor' do
      distant_actor = FactoryBot.create :distant_actor
      entity.fedipub_actor.block! distant_actor
      allow(Fedipub::Utils::Object).to receive(:find_or_initialize).with(entity.federated_url).and_return(entity)
      allow(entity).to receive(:run_callbacks)

      expect(described_class.perform(activity.merge('actor' => distant_actor.federated_url))).to be true
      expect(entity).not_to have_received(:run_callbacks)
    end

    it 'returns true when no target entity is resolved' do
      allow(Fedipub::Utils::Object).to receive(:find_or_initialize).and_return(nil)
      expect(described_class.perform(activity)).to be true
    end
  end
end
