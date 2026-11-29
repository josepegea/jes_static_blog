# How to start the local web server

	$ nix develop          # on NixOS; provides Ruby and build tools
	$ bundle install
	$ cd site
	$ bundle exec rake live

Then go to http://localhost:3000/

`rake live` runs `nanoc live` (from the `nanoc-live` gem): it serves the site,
recompiles it whenever something in `content/`, `layouts/`, `lib/`, `Rules` or
`nanoc.yaml` changes, and reloads the page in the browser. Restart it after
editing `config/deploy.yml`.

To serve an already compiled site without watching for changes, use
`bundle exec rake view` (`nanoc view`).
