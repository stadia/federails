# Shared example to break up code, but this is only used by Actor

RSpec.shared_examples 'Blocker' do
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
