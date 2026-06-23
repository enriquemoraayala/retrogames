// @ts-check
import { defineConfig } from 'astro/config';
import cloudflare from '@astrojs/cloudflare';

// https://astro.build/config
export default defineConfig({
  output: 'server',
  adapter: cloudflare({
    platformProxy: {
      enabled: true,
    },
    // Disable Astro sessions (we don't need a SESSION KV binding).
    sessionKVBindingName: undefined,
  }),
  // Avoid the runtime sharp dependency on Workers; we don't use the Image
  // service yet, but this keeps things tidy when we do.
  image: {
    service: { entrypoint: 'astro/assets/services/noop' },
  },
});

