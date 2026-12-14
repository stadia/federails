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

      it 'includes federation_reply_recipients from the entity' do
        entity = Fixtures::Classes::FakeDataModel.create!(
          title:   'A reply',
          content: 'reply content',
          user_id: FactoryBot.create(:user).id
        )
        allow(entity).to receive(:federation_reply_recipients).and_return(['https://remote.example/users/original'])

        activity = described_class.create(actor: alice, entity: entity, action: 'Create')
        expect(activity.cc).to include('https://remote.example/users/original')
      end

      it 'deduplicates recipients when followers_url overlaps with reply recipients' do
        entity = Fixtures::Classes::FakeDataModel.create!(
          title:   'A reply',
          content: 'reply content',
          user_id: FactoryBot.create(:user).id
        )
        allow(entity).to receive(:federation_reply_recipients).and_return([alice.followers_url])

        activity = described_class.create(actor: alice, entity: entity, action: 'Create')
        expect(activity.cc.count(alice.followers_url)).to eq 1
      end

      it 'filters out invalid or non-HTTP URLs from federation_reply_recipients' do
        entity = Fixtures::Classes::FakeDataModel.create!(
          title:   'A reply',
          content: 'reply content',
          user_id: FactoryBot.create(:user).id
        )
        recipients = [
          'https://remote.example/users/original',
          'not-a-valid-url',
          'javascript:alert(1)',
          '',
        ]
        allow(entity).to receive(:federation_reply_recipients).and_return(recipients)

        activity = described_class.create(actor: alice, entity: entity, action: 'Create')
        expect(activity.cc).to include('https://remote.example/users/original')
        expect(activity.cc).not_to include('not-a-valid-url')
        expect(activity.cc).not_to include('javascript:alert(1)')
        expect(activity.cc).not_to include('')
      end
    end

    describe 'serializing to field' do
      let(:addresses) { ['https://example.com/@abc123', 'https://example.social/@def456'] }
      let(:activity) { described_class.create!(actor: alice, entity: bob, action: 'Create', to: addresses) }

      it 'preserves explicitly set to addresses' do
        a = described_class.find(activity.id)
        expect(a.to).to eq addresses
      end
    end

    [:result, :instrument].each do |attr|
      describe "serializing #{attr} field" do
        let(:addresses) { ['https://example.com/@abc123', 'https://example.social/@def456'] }
        let(:activity) { described_class.create!(actor: alice, entity: bob, action: 'Create', attr => addresses) }

        it "preserves explicitly set #{attr} addresses" do
          a = described_class.find(activity.id)
          expect(a.public_send(attr)).to eq addresses
        end
      end
    end

    describe 'serializing cc field' do
      let(:addresses) { ['https://example.com/@abc123', 'https://example.social/@def456'] }
      let(:activity) { described_class.create!(actor: alice, entity: bob, action: 'Create', cc: addresses) }

      it 'preserves explicitly set cc addresses alongside defaults' do
        a = described_class.find(activity.id)
        addresses.each do |addr|
          expect(a.cc).to include(addr)
        end
      end

      it 'merges default followers into cc' do
        a = described_class.find(activity.id)
        expect(a.cc).to include(alice.followers_url)
      end
    end

    context 'when partial addressing is provided' do
      it 'does not merge followers when to is not public' do
        custom_to = ['https://remote.example/users/someone']
        activity = described_class.create!(actor: alice, entity: alice, action: 'Create', to: custom_to)

        expect(activity.to).to eq custom_to
        expect(activity.cc).to be_nil
      end

      it 'merges followers into cc when to defaults to public via bto' do
        activity = described_class.create!(
          actor: alice, entity: alice, action: 'Create',
          bto: ['https://remote.example/users/secret']
        )

        expect(activity.to).to eq [Fediverse::Collection::PUBLIC]
        expect(activity.cc).to include(alice.followers_url)
      end

      it 'includes reply recipients even for directed activities' do
        entity = Fixtures::Classes::FakeDataModel.create!(
          title:   'A reply',
          content: 'reply content',
          user_id: FactoryBot.create(:user).id
        )
        allow(entity).to receive(:federation_reply_recipients).and_return(['https://remote.example/users/original'])

        activity = described_class.create!(
          actor: alice, entity: entity, action: 'Create',
          to: ['https://remote.example/users/original']
        )

        expect(activity.cc).to include('https://remote.example/users/original')
      end

      it 'includes reply recipients and followers when cc is explicitly provided for public activity' do
        entity = Fixtures::Classes::FakeDataModel.create!(
          title:   'A reply',
          content: 'reply content',
          user_id: FactoryBot.create(:user).id
        )
        allow(entity).to receive(:federation_reply_recipients).and_return(['https://remote.example/users/original'])

        activity = described_class.create!(
          actor: alice, entity: entity, action: 'Create',
          cc: ['https://other.example/users/mentioned']
        )

        expect(activity.cc).to include('https://remote.example/users/original')
        expect(activity.cc).to include('https://other.example/users/mentioned')
        expect(activity.cc).to include(alice.followers_url)
      end
    end

    describe '#entity' do
      it 'returns the associated record for a resolvable entity_type' do
        activity = described_class.create!(actor: alice, entity: bob, action: 'Create')

        expect(activity.reload.entity).to eq bob
      end

      it 'returns nil instead of raising when entity_type no longer maps to a class' do
        activity = described_class.create!(actor: alice, entity: bob, action: 'Create')
        # Simulate a dangling record left by a renamed/removed model class.
        activity.update_columns(entity_type: 'NoLongerAModel') # rubocop:disable Rails/SkipsModelValidations

        expect { activity.reload.entity }.not_to raise_error
        expect(activity.entity).to be_nil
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
