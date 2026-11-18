require_relative 'lib/fedipub/version'

Gem::Specification.new do |spec|
  spec.required_ruby_version = '>= 3.3.0'
  spec.name        = 'fedipub'
  spec.version     = Fedipub::VERSION
  spec.authors     = ['Manuel Tancoigne']
  spec.email       = ['manu@experimentslabs.com']
  spec.homepage    = 'https://experimentslabs.com'
  spec.summary     = 'An ActivityPub engine for Ruby on Rails'
  spec.description = spec.summary
  spec.license     = 'MIT'

  spec.metadata['rubygems_mfa_required'] = 'true'
  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = 'https://gitlab.com/fedipub/fedipub/'
  spec.metadata['changelog_uri'] = 'https://gitlab.com/fedipub/fedipub/-/blob/main/CHANGELOG.md'

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir['{app,config,db,lib}/**/*', 'LICENSE', 'Rakefile', 'README.md']
  end

  spec.add_dependency 'faraday'
  spec.add_dependency 'faraday-follow_redirects'
  spec.add_dependency 'jbuilder', '~> 2.7'
  spec.add_dependency 'json', '~> 2.0' # Pinned to v2 because of json-ld error on v3: https://github.com/ruby-rdf/json-ld/issues/68
  spec.add_dependency 'json-ld', '>= 3.2.0'
  spec.add_dependency 'json-ld-preloaded', '>= 3.2.0'
  spec.add_dependency 'kaminari', '>= 1.2.0'
  spec.add_dependency 'linzer', '~> 0.8'
  spec.add_dependency 'ostruct', '>= 0.6.3'
  spec.add_dependency 'pundit', '>= 2.3.0'
  spec.add_dependency 'rails', '>= 7.2.0'
end
