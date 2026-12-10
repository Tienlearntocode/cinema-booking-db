import path from 'node:path';
import { defineConfig } from 'vitest/config';

const nodeModulesDir = path.resolve(import.meta.dirname, 'node_modules');

export default defineConfig({
  resolve: {
    tsconfigPaths: true,
    alias: {
      '@testcontainers/postgresql': path.join(nodeModulesDir, '@testcontainers/postgresql'),
      testcontainers: path.join(nodeModulesDir, 'testcontainers'),
      pg: path.join(nodeModulesDir, 'pg'),
      '@prisma/client': path.join(nodeModulesDir, '@prisma/client'),
      '@nestjs/common': path.join(nodeModulesDir, '@nestjs/common'),
      vitest: path.join(nodeModulesDir, 'vitest'),
    },
  },
  test: {
    globals: true,
    root: '..',
    include: ['tests/**/*.spec.ts'],
    testTimeout: 120_000,
    hookTimeout: 120_000,
    fileParallelism: false,
  },
});
