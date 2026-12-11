require 'bundler'
require 'open-uri'
require 'csv'

# Load .env in development
begin; require 'dotenv'; Dotenv.load; rescue LoadError; end

Rack::Utils # Patch
require './src/app'

Bundler.require(:default, App.env)


use Rack::Cors do
  allow do
    origins(
      /\Ahttps?:\/\/(?:www\.)?abivyagroup\.com\z/, # production (http/https, with/without www)
      'http://localhost:3000',
      'http://localhost:5173'
    )
    resource '*', headers: :any, methods: [:get, :post, :delete, :put, :patch, :options, :head],
                  credentials: false
  end
end

begin
  App.load!
rescue Exception => e
  # Print one clear line so the real cause is easy to spot in hosting logs.
  warn "BOOT FAILED: #{e.class}: #{e.message}"
  raise
end

run App::Routes

# Auto-reload only when the dev-only 'listen' gem is installed (it is not in the Docker image).
if App.development? && defined?(Listen)
  Listen.to(File.expand_path(File.dirname(__FILE__)), only: %r{.rb$}) do |added, modified, removed|
    files_to_reload = added + modified
    
    App.logger.info("Reloading: #{files_to_reload.join(', ')}")
    
    # Handle route file specially to ensure proper reloading
    if files_to_reload.any? { |f| f.include?('routes.rb') }
      App.logger.info("Routes file changed, consider restarting the server for full effect")
      # Optionally implement more sophisticated routes reloading here
    end
    
    # Reload all changed files
    files_to_reload.each do |f|
      begin
        load(f)
        App.logger.info("Successfully reloaded: #{f}")
      rescue => e
        App.logger.error("Error reloading #{f}: #{e.message}")
        App.logger.error(e.backtrace.join("\n"))
      end
    end
  end.start
end
