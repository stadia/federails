---
title: Common questions
nav_order: 30
---

# Common questions

- **I want distant actors to have an _entity_ too**

  In the _entity_ model, override the `create_fedipub_actor_as_local?`. Its return value will determine if the related actor is local or not.
  ```rb
  class Author < ApplicationRecord
    include Fedipub::ActorEntity
    #...
    
    private
  
    def create_fedipub_actor_as_local?
      false # All actors related to Author model are created as distant Actors 
    end
  end
  ```
- **I use FactoryBot, how can I use the Fedipub factories in my specs?**

  You can include the Fedipub factories this way in your spec helper:
  ```rb
  FactoryBot.definition_file_paths << Fedipub::Engine.root.join('spec', 'factories')
  FactoryBot.reload # May be optional given your setup
  ```
