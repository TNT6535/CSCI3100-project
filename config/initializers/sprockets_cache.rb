# Sprockets stores its compile cache in tmp/cache/assets using atomic renames.
# On some Windows filesystems that rename fails with EACCES, which breaks every
# page that renders a stylesheet. An in-memory cache compiles and serves assets
# normally, only without persisting the cache between server restarts.
#
# Development and test use the in-memory store so both the local server and the
# test suite behave the same way on Windows and Linux. Production keeps the
# default file store.
if Rails.env.development? || Rails.env.test?
  Rails.application.config.assets.configure do |environment|
    environment.cache = Sprockets::Cache::MemoryStore.new(2_000)
  end
end
