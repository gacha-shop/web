# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Next.js 16 application built with React 19, TypeScript, and Tailwind CSS 4. The project is called "gacha-store" and uses the Next.js App Router architecture.

**Product Vision**: A nationwide location-based platform for gacha shops and figure shops in Korea, connecting consumers with shops and providing inventory search, reviews, and community features.

**📋 Full Product Specification**: See [docs/PRODUCT_SPEC.md](docs/PRODUCT_SPEC.md) for detailed feature requirements, data collection strategy, business model, and development roadmap.

## Development Commands

```bash
# Start development server (localhost:3000)
npm run dev

# Build for production
npm run build

# Start production server
npm start

# Run linter
npm run lint
```

## Tech Stack

- **Framework**: Next.js 16.0.0 with App Router
- **React**: 19.2.0
- **TypeScript**: v5 with strict mode enabled
- **Styling**: Tailwind CSS 4 (via @tailwindcss/postcss)
- **Linting**: ESLint 9 with Next.js configuration
- **Fonts**: Geist Sans and Geist Mono (via next/font/google)

## Project Structure

- `app/` - Next.js App Router directory
  - `layout.tsx` - Root layout with font configuration and metadata
  - `page.tsx` - Home page component
  - `globals.css` - Global styles with Tailwind CSS imports and CSS custom properties
- `public/` - Static assets (SVG files)
- `next.config.ts` - Next.js configuration (TypeScript)
- `tsconfig.json` - TypeScript configuration with strict mode and path alias `@/*`
- `eslint.config.mjs` - ESLint configuration (modern flat config format)
- `postcss.config.mjs` - PostCSS configuration for Tailwind CSS 4

## Key Configuration Details

### TypeScript
- Path alias configured: `@/*` maps to project root
- Target: ES2017
- Strict mode enabled
- JSX mode: react-jsx

### Tailwind CSS 4
- Uses new `@import "tailwindcss"` syntax in globals.css
- Custom theme variables defined inline using `@theme inline`
- CSS custom properties for colors: `--background` and `--foreground`
- Font variables: `--font-geist-sans` and `--font-geist-mono`
- Dark mode support via `prefers-color-scheme`

### ESLint
- Uses modern flat config format (eslint.config.mjs)
- Extends Next.js core-web-vitals and TypeScript presets
- Ignores: `.next/`, `out/`, `build/`, `next-env.d.ts`

## Architecture Notes

This is a fresh Next.js 16 App Router project. The architecture follows Next.js conventions:

- **Server Components by default**: Components in `app/` are React Server Components unless marked with `'use client'`
- **File-based routing**: Routes are defined by folder structure in `app/` directory
- **Layout system**: Shared UI defined in `layout.tsx`, wraps all pages
- **Static assets**: Place in `public/` directory, reference from root path (e.g., `/next.svg`)

## Styling Approach

The project uses Tailwind CSS 4 with utility-first classes. Global theme variables are defined in `globals.css` using CSS custom properties and the new `@theme inline` directive. Dark mode is handled automatically via system preferences.
