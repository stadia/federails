# frozen_string_literal: true

# This file generated automatically from https://purl.archive.org/miscellany
require 'json/ld'
module JSON
  module LD
    class Context
      add_preloaded('https://purl.archive.org/miscellany') do
        new(processingMode: 'json-ld-1.1', term_definitions: {
              'Hashtag'                   => TermDefinition.new('Hashtag', id: 'https://www.w3.org/ns/activitystreams#Hashtag', simple: true),
              'as'                        => TermDefinition.new('as', id: 'https://www.w3.org/ns/activitystreams#', simple: true, prefix: true),
              'manuallyApprovesFollowers' => TermDefinition.new('manuallyApprovesFollowers', id: 'https://www.w3.org/ns/activitystreams#manuallyApprovesFollowers'),
              'movedTo'                   => TermDefinition.new('movedTo', id: 'https://www.w3.org/ns/activitystreams#movedTo', type_mapping: '@id'),
              'sensitive'                 => TermDefinition.new('sensitive', id: 'https://www.w3.org/ns/activitystreams#sensitive'),
              'xsd'                       => TermDefinition.new('xsd', id: 'http://www.w3.org/2001/XMLSchema#', simple: true, prefix: true),
            })
      end
      alias_preloaded('http://purl.archive.org/miscellany', 'https://purl.archive.org/miscellany')
    end
  end
end
