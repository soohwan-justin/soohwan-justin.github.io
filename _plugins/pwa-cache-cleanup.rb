# Replace the old cache-first worker even when a blog tab is still open.
Jekyll::Hooks.register :pages, :post_render do |page|
    next unless page.path == 'assets/js/dist/sw.min.js'
    next unless page.site.config.dig('pwa', 'cache', 'enabled') == false

    page.output = <<~JS
        self.addEventListener('install', event => {
            event.waitUntil(self.skipWaiting());
        });

        self.addEventListener('activate', event => {
            event.waitUntil(caches.keys().then(names => Promise.all(
                names.filter(name => name.startsWith('chirpy-'))
                    .map(name => caches.delete(name))
            )));
        });
    JS
end
