if @actor.tombstoned?
  json.partial! 'fedipub/rails/server/actors/tombstone', actor: @actor
else
  json.partial! 'fedipub/rails/server/actors/actor', actor: @actor
end
