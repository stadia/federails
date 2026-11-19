require 'rails_helper'

RSpec.describe '/federation/published', type: :request do
  describe 'GET /federation/published/comments/:id' do
    let(:comment) { FactoryBot.create :comment }

    it 'renders a successful response' do
      get fedipub.server_published_url(publishable_type: 'comments', id: comment.id)

      expect(response).to be_successful
    end

    it 'includes standard JSON-LD context' do
      get fedipub.server_published_url(publishable_type: 'comments', id: comment.id)
      json = response.parsed_body
      expect(json['@context']).to include('https://www.w3.org/ns/activitystreams')
    end

    it 'includes additional JSON-LD context' do # rubocop:todo RSpec/MultipleExpectations
      get fedipub.server_published_url(publishable_type: 'comments', id: comment.id)
      json = response.parsed_body
      expect(json['@context']).to include('https://purl.archive.org/miscellany')
      expect(json['@context']).to include(hash_including('Hashtag' => 'as:Hashtag'))
    end

    it 'includes interactionPolicy JSON-LD context' do
      get fedipub.server_published_url(publishable_type: 'comments', id: comment.id)
      json = response.parsed_body
      expect(json['@context']).to include(hash_including('gts' => 'https://gotosocial.org/ns#'))
    end

    it 'includes interactionPolicy' do
      get fedipub.server_published_url(publishable_type: 'comments', id: comment.id)
      json = response.parsed_body
      expect(json['interactionPolicy']).to eq({ 'canQuote' => { 'automaticApproval' => ['https://www.w3.org/ns/activitystreams#Public'] } })
    end

    context 'when the comment does not exist' do
      it 'renders an error' do
        get fedipub.server_published_url(publishable_type: 'comments', id: 'invalid')

        expect(response).to have_http_status :not_found
      end
    end
  end
end
