# Got from nanoc-skeleton
# See https://github.com/alessandro1997/nanoc-skeleton

source 'https://rubygems.org'

gem 'nanoc', '~> 4.14'

# Static web server for `nanoc view`
gem 'adsf', '~> 1.5'
gem 'webrick', '~> 1.9'

# Markdown support
gem 'kramdown', '~> 2.6'

# Needed for SiteMaps
gem 'builder', '~> 3.3'

# Needed by `nanoc check`
gem 'nokogiri', '~> 1.19'

# Basic Ruby Kung-Fu
gem 'activesupport', '~> 8.1'

gem 'rake', '~> 13.4'

# Plugins auto-loaded by nanoc (SASS filter, `nanoc live`)
group :nanoc do
  gem 'nanoc-dart-sass', '~> 2.0'
  gem 'nanoc-live', '~> 1.1'
end

group :debug, optional: true do
  gem 'debug', '~> 1.11'
end
