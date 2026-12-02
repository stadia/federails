require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::UndoDeleteHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  context 'with a valid incoming Undo/Delete activity' do
    context 'with a DataEntity' do
      let(:entity) do
        Fixtures::Classes::FakeArticleDataModel.create! fedipub_actor_id: distant_actor.id,
                                                        federated_url:    'https://example.com/data/1',
                                                        title:            'A title',
                                                        content:          'the content',
                                                        deleted_at:       Time.current
      end

      let!(:payload) do
        {
          'type'   => 'Undo',
          'actor'  => entity.fedipub_actor.federated_url,
          'object' => 'https://example.com/activities/delete_123',
        }
      end

      it 'triggers the "on_fedipub_undelete_requested" callback' do
        allow(Fediverse::Request).to receive(:dereference).with(payload['object']).and_return({ 'type' => 'Delete', 'id' => payload['object'], 'object' => entity.federated_url }).once

        expect { described_class.send(:perform, payload) }.to raise_error 'on_fedipub_undelete_requested called'
      end
    end

    context 'with an Actor' do
      let(:entity) { FactoryBot.create :distant_actor, tombstoned_at: Time.current }

      let!(:payload) do
        {
          'type'   => 'Undo',
          'actor'  => entity.federated_url,
          'object' => 'https://example.com/activities/delete_123',
        }
      end

      it 'triggers the "on_fedipub_undelete_requested" callback' do
        allow(Fediverse::Request).to receive(:dereference).with(payload['object']).and_return({ 'type' => 'Delete', 'id' => payload['object'], 'object' => entity.federated_url }).once
        allow(Fedipub::Utils::Actor).to receive(:untombstone!)

        described_class.send(:perform, payload)
        expect(Fedipub::Utils::Actor).to have_received(:untombstone!).once
      end
    end
  end

  describe '.perform' do
    context 'with a DataEntity' do
      let(:entity) do
        Fixtures::Classes::FakeArticleDataModel.create!(
          fedipub_actor_id: distant_actor.id,
          federated_url:    'https://example.com/data/1',
          title:            'A title',
          content:          'the content',
          deleted_at:       Time.current
        )
      end

      let!(:payload) do
        {
          'type'   => 'Undo',
          'actor'  => entity.fedipub_actor.federated_url,
          'object' => 'https://example.com/activities/delete_123',
        }
      end

      it 'triggers the "on_fedipub_undelete_requested" callback' do
        allow(Fediverse::Request).to receive(:dereference)
          .with(payload['object'])
          .and_return({ 'type' => 'Delete', 'id' => payload['object'], 'object' => entity.federated_url }).once

        expect { described_class.perform(payload) }.to raise_error('on_fedipub_undelete_requested called')
      end
    end

    context 'with an Actor' do
      let(:entity) { FactoryBot.create :distant_actor, tombstoned_at: Time.current }

      let!(:payload) do
        {
          'type'   => 'Undo',
          'actor'  => entity.federated_url,
          'object' => 'https://example.com/activities/delete_123',
        }
      end

      it 'triggers the "on_fedipub_undelete_requested" callback' do
        allow(Fediverse::Request).to receive(:dereference)
          .with(payload['object'])
          .and_return({ 'type' => 'Delete', 'id' => payload['object'], 'object' => entity.federated_url }).once
        allow(Fedipub::Utils::Actor).to receive(:untombstone!)

        described_class.perform(payload)
        expect(Fedipub::Utils::Actor).to have_received(:untombstone!).once
      end
    end

    it 'returns without raising when the delete activity cannot be dereferenced' do
      payload = {
        'type'   => 'Undo',
        'actor'  => distant_actor.federated_url,
        'object' => 'https://example.com/activities/missing-delete',
      }

      allow(Fediverse::Request).to receive(:dereference).with(payload['object']).and_return(nil)

      expect { described_class.perform(payload) }.not_to raise_error
    end
  end
end
