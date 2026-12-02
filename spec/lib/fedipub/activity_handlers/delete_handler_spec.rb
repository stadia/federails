require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::DeleteHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  context 'with a valid incoming Delete activity' do
    context 'with a DataEntity' do
      let(:payload) do
        {
          'type'   => 'Delete',
          'actor'  => entity.fedipub_actor.federated_url,
          'object' => entity.federated_url,
          'delete' => Time.current,
        }
      end
      let!(:entity) { Fixtures::Classes::FakeArticleDataModel.create! fedipub_actor_id: distant_actor.id, federated_url: 'https://example.com/data/1', title: 'A title', content: 'the content' }

      it 'triggers the "on_fedipub_delete_requested"' do
        expect { described_class.send(:perform, payload) }.to raise_error 'on_fedipub_delete_requested called'
      end
    end

    context 'with an Actor' do
      let!(:entity) { FactoryBot.create :distant_actor }
      let(:payload) do
        {
          'type'   => 'Delete',
          'actor'  => entity.federated_url,
          'object' => entity.federated_url,
          'delete' => Time.current,
        }
      end

      it 'triggers the "on_fedipub_delete_requested"' do
        allow(Fedipub::Utils::Actor).to receive(:tombstone!)

        described_class.send(:perform, payload)
        expect(Fedipub::Utils::Actor).to have_received(:tombstone!).once
      end
    end
  end

  describe '.perform' do
    context 'with a DataEntity' do
      let(:payload) do
        {
          'type'   => 'Delete',
          'actor'  => entity.fedipub_actor.federated_url,
          'object' => entity.federated_url,
          'delete' => Time.current,
        }
      end
      let!(:entity) do
        Fixtures::Classes::FakeArticleDataModel.create!(
          fedipub_actor_id: distant_actor.id,
          federated_url:    'https://example.com/data/1',
          title:            'A title',
          content:          'the content'
        )
      end

      it 'triggers the "on_fedipub_delete_requested"' do
        expect { described_class.perform(payload) }.to raise_error('on_fedipub_delete_requested called')
      end
    end

    context 'with an Actor' do
      let!(:entity) { FactoryBot.create :distant_actor }
      let(:payload) do
        {
          'type'   => 'Delete',
          'actor'  => entity.federated_url,
          'object' => entity.federated_url,
          'delete' => Time.current,
        }
      end

      it 'triggers the "on_fedipub_delete_requested"' do
        allow(Fedipub::Utils::Actor).to receive(:tombstone!)

        described_class.perform(payload)
        expect(Fedipub::Utils::Actor).to have_received(:tombstone!).once
      end
    end
  end
end
