# Sprockets stores its compile cache in tmp/cache/assets using atomic renames.
# On some Windows filesystems that rename fails with EACCES, which breaks every
# page that renders a stylesheet. An in-memory cache compiles and serves assets
# normally, only without persisting the cache between server restarts.
#
# Development and test use the in-memory store so the local server and the test
# suite behave the same way on Windows and Linux. A production build can opt in
# with SPROCKETS_MEMORY_CACHE=true (handy for local production smoke tests);
# on Linux hosts such as Render the default file store is used.
if Rails.env.development? || Rails.env.test? || ENV["SPROCKETS_MEMORY_CACHE"] == "true"
  Rails.application.config.assets.configure do |environment|
    environment.cache = Sprockets::Cache::MemoryStore.new(2_000)
  end
end
