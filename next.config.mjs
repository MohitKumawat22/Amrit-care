/** @type {import('next').NextConfig} */
const nextConfig = {
  // Self-contained server bundle for Docker / AWS (.next/standalone/server.js)
  output: "standalone",
  webpack: (config) => {
    config.module.rules.push({
      test: /\.(glb|gltf)$/,
      use: { loader: "file-loader" },
    });
    return config;
  },
  turbopack: {},
};
export default nextConfig;
