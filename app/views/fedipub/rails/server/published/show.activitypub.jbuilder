if @publishable.fedipub_tombstoned?
  json.partial! 'fedipub/rails/server/published/tombstone', publishable: @publishable
else
  json.partial! 'fedipub/rails/server/published/publishable', publishable: @publishable
end
