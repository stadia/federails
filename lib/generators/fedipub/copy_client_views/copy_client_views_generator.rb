module Fedipub
  class CopyClientViewsGenerator < ::Rails::Generators::Base
    source_root File.expand_path('../../../../app/views', __dir__)

    def copy_views
      directory 'fedipub/rails/client', ::Rails.root.join('app', 'views', 'fedipub', 'rails', 'client')
    end
  end
end
