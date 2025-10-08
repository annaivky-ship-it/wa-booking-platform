/** @type {import('next').NextConfig} */
const nextConfig = {
  reactStrictMode: true,
  experimental: {
    appDir: true
  },
  // Enable Tailwind JIT and other features
  compiler: {
    styledComponents: true
  }
};

module.exports = nextConfig;