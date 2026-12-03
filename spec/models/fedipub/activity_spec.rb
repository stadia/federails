require 'rails_helper'

module Fedipub
  RSpec.describe Activity, type: :model do
    let(:alice) { FactoryBot.create :local_actor }
    let(:bob) { FactoryBot.create :local_actor }

    describe 'delivery' do
      it 'delivers activities of local actors' do
        expect { described_class.create!(actor: alice, entity: bob, action: 'Create') }.to have_enqueued_job(NotifyInboxJob)
      end

      it 'does not deliver activities received from distant actors' do
        distant_actor = FactoryBot.create :distant_actor
        expect { described_class.create!(actor: distant_actor, entity: alice, action: 'QuoteRequest') }.not_to have_enqueued_job(NotifyInboxJob)
      end
    end

    it 'is not valid if entity blocks activity actor' do
      alice.block! bob
      activity = described_class.build(actor: bob, entity: alice, action: 'Follow')
      activity.validate
      expect(activity.errors[:entity]).to include 'is invalid'
    end

    it 'is not valid if entity actor blocks activity actor' do
      alice.block! bob
      note = FactoryBot.create :post, fedipub_actor: alice
      activity = described_class.build(actor: bob, entity: note, action: 'Like')
      activity.validate
      expect(activity.errors[:entity]).to include 'is invalid'
    end

    context 'when using default addressing' do
      it 'has public collection in to: field' do
        activity = described_class.create(actor: alice, entity: alice, action: 'Create')
        expect(activity.to).to eq [Fediverse::Collection::PUBLIC]
      end

      it 'has actor followers collection in cc: field' do
        activity = described_class.create(actor: alice, entity: alice, action: 'Create')
        expect(activity.cc).to include alice.followers_url
      end

      it 'has entity followers collection in cc: field if it has one' do
        activity = described_class.create(actor: alice, entity: bob, action: 'Create')
        expect(activity.cc).to include bob.followers_url
      end
    end

    [:to, :cc, :instrument, :result].each do |attr|
      describe "serializing #{attr} field" do
        let(:addresses) { ['https://example.com/@abc123', 'https://example.social/@def456'] }
        let(:activity) { described_class.create!(:actor => alice, :entity => bob, :action => 'Create', attr => addresses) }

        it 'serializes and deserializes multiple addresses correctly' do
          a = described_class.find(activity.id)
          expect(a.send(attr)).to eq addresses
        end
      end
    end

    context 'when building a feed' do
      let(:post) { FactoryBot.create :post, fedipub_actor: bob }

      before do
        FactoryBot.create :following, :accepted, actor: alice, target_actor: bob
      end

      it 'includes activities from followed users' do
        expect(described_class.feed_for(alice)).to include described_class.find_by(action: 'Create', entity: post)
      end

      it 'excludes activities from users that have blocked us' do
        bob.block! alice
        expect(described_class.feed_for(alice)).not_to include described_class.find_by(action: 'Create', entity: post)
      end

      it 'excludes activities from users that we have blocked' do
        alice.block! bob
        expect(described_class.feed_for(alice)).not_to include described_class.find_by(action: 'Create', entity: post)
      end
    end
  end
end
