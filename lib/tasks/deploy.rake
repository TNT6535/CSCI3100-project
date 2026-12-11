namespace :deploy do
  # Render's free instances have an ephemeral filesystem, so the SQLite file is
  # recreated on every deploy/restart. This task prepares the schema and fills
  # the demo data when the database is still empty. It is also safe to run on a
  # persistent volume because seeding is skipped once societies exist.
  desc "Prepare the database and seed demo data on first boot"
  task boot: :environment do
    Rake::Task["db:prepare"].invoke

    if Society.none?
      puts "Empty database detected: loading demo seeds."
      load Rails.root.join("db/seeds.rb")
    else
      puts "Database already contains data: skipping demo seeds."
    end
  end
end
