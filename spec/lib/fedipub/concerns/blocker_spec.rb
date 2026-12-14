require 'rails_helper'

# Separated out to break up code, but this concern is only used by Actor

RSpec.describe Fedipub::Concerns::Blocker do
  let(:actor) { FactoryBot.create :local_actor }

  context 'with a known evil actor' do
    let(:evil) { FactoryBot.create :distant_actor }

    it 'can create a block' do
      expect { actor.block!(evil) }.to change(Fedipub::Block, :count).by(1)
    end

    it 'creates block owned by the initiating actor' do
      new_block = actor.block!(evil)
      expect(new_block.actor).to eq actor
    end

    it 'blocks the evil actor' do
      new_block = actor.block!(evil)
      expect(new_block.blocked_actor).to eq evil
    end

    it 'can query if the actor blocked the evil actor' do
      actor.block!(evil)
      expect(actor.blocks?(evil)).to be true
    end

    it 'can query if the evil actor is blocked by the actor' do
      actor.block!(evil)
      expect(evil.blocked_by?(actor)).to be true
    end

    it 'removes followings in both directions' do
      Fedipub::Following.create!(actor: evil, target_actor: actor, status: :accepted)
      Fedipub::Following.create!(actor: actor, target_actor: evil)

      actor.block!(evil)

      expect(Fedipub::Following.with_actor(evil)).to be_empty
    end
  end

  context 'with an unknown evil actor account name' do
    let(:evil) { '@mtancoigne@mamot.fr' }

    it 'can create a block' do
      VCR.use_cassette 'dummy/actor/find_by_account_get' do
        expect { actor.block!(evil) }.to change(Fedipub::Block, :count).by(1)
      end
    end

    it 'creates block owned by the initiating actor' do
      VCR.use_cassette 'dummy/actor/find_by_account_get' do
        new_block = actor.block!(evil)
        expect(new_block.actor).to eq actor
      end
    end

    it 'blocks the evil actor' do
      VCR.use_cassette 'dummy/actor/find_by_account_get' do
        new_block = actor.block!(evil)
        expect(new_block.blocked_actor.at_address).to eq evil
      end
    end
  end

  context 'with an unknown evil actor federation URL' do
    let(:evil) { 'https://mamot.fr/users/mtancoigne' }

    it 'can create a block' do
      VCR.use_cassette 'dummy/actor/find_by_federation_url_get' do
        expect { actor.block!(evil) }.to change(Fedipub::Block, :count).by(1)
      end
    end

    it 'creates block owned by the initiating actor' do
      VCR.use_cassette 'dummy/actor/find_by_federation_url_get' do
        new_block = actor.block!(evil)
        expect(new_block.actor).to eq actor
      end
    end

    it 'blocks the evil actor' do
      VCR.use_cassette 'dummy/actor/find_by_federation_url_get' do
        new_block = actor.block!(evil)
        expect(new_block.blocked_actor.at_address).to eq '@mtancoigne@mamot.fr'
      end
    end
  end
end
