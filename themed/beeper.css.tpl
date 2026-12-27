/* Omarchy skin for Beeper. It only sets Beeper's own colour variables, so it does
   not depend on class names that change between releases. Surfaces follow the
   Omarchy shell: foreground over background in small steps, flat, framed. */

:root, body {
  color-scheme: {{ mode }} !important;
  --font-family: var(--omarchy-font), TwemojiFlags, Twemoji, "Noto Color Emoji", monospace !important;
  --font-family-mono: var(--omarchy-font), monospace !important;


  /* Text */
  --appearance-color-text-primary: {{ foreground }} !important;
  --appearance-color-text-secondary: {{ mix background foreground 70% }} !important;
  --appearance-color-text-tertiary: {{ mix background foreground 50% }} !important;
  --appearance-color-text-quaternary: {{ mix background foreground 30% }} !important;
  --appearance-color-text-inverse: {{ background }} !important;
  --color-text-primary: {{ foreground }} !important;
  --color-text-secondary: {{ mix background foreground 70% }} !important;
  --color-text-tertiary: {{ mix background foreground 50% }} !important;
  --color-text-neutrals: {{ foreground }} !important;
  --color-text-neutrals-weak: {{ mix background foreground 75% }} !important;
  --color-text-neutrals-subtle: {{ mix background foreground 60% }} !important;
  --color-text-translucent: {{ foreground }} !important;
  --color-text-translucent-weak: {{ mix background foreground 75% }} !important;
  --color-text-translucent-subtle: {{ mix background foreground 60% }} !important;
  --color-text-button-secondary: {{ foreground }} !important;
  --color-text-button-secondary-disabled: {{ mix background foreground 50% }} !important;
  --color-on-surface: {{ foreground }} !important;
  --color-on-surface-variant: {{ mix background foreground 65% }} !important;
  --color-fg: {{ foreground }} !important;
  --color-container-content-base-1: {{ mix background foreground 65% }} !important;
  --color-on-secondary-container: {{ foreground }} !important;
  --color-icon-translucent: {{ mix background foreground 65% }} !important;
  --color-icon-translucent-strong: {{ foreground }} !important;
  --color-icon-translucent-weak: {{ mix background foreground 45% }} !important;

  /* Surfaces */
  --appearance-color-bg-primary: {{ background }} !important;
  --appearance-color-bg-secondary: {{ background }} !important;
  --appearance-color-bg-primary-elevated: {{ mix background foreground 4% }} !important;
  --appearance-color-bg-secondary-elevated: {{ mix background foreground 6% }} !important;
  --appearance-color-bg-inverse: {{ foreground }} !important;
  --appearance-color-bg-fill-on-secondary: {{ mix background foreground 8% }} !important;
  --appearance-color-bubble-in-bg: {{ mix background foreground 8% }} !important;
  --transparency-main-window-bg: {{ background }} !important;
  --transparency-spacebar-fixed-bg: {{ background }} !important;
  --left-pane-bg: {{ background }} !important;
  --theme-bg: {{ background }} !important;
  --theme-background-gradient: {{ background }} !important;
  --color-bg: {{ background }} !important;
  --color-surface: {{ background }} !important;
  --color-surface-dim: {{ mix background foreground 4% }} !important;
  --color-surface-dark: {{ foreground }} !important;
  --color-primary-container: {{ mix background foreground 6% }} !important;
  --color-secondary-container: {{ mix background foreground 8% }} !important;
  --color-container-inside-secondary-container: {{ mix background foreground 14% }} !important;
  --color-tertiary-container: {{ mix background foreground 5% }} !important;
  --color-background-elevated: {{ mix background foreground 4% }} !important;
  --color-background-elevated-hover: {{ mix background foreground 10% }} !important;
  --color-background-grouped: {{ mix background foreground 4% }} !important;
  --color-background-grouped-weak: {{ background }} !important;
  --color-background-input: {{ mix background foreground 4% }} !important;
  --color-background-menu-opaque: {{ background }} !important;
  --color-background-message-bubble-received: {{ mix background foreground 8% }} !important;
  --color-background-emoji-mart: {{ background }} !important;
  --color-background-select: {{ mix background foreground 8% }} !important;
  --color-background-select-disabled: {{ mix background foreground 4% }} !important;
  --color-background-button-secondary: {{ mix background foreground 8% }} !important;
  --color-background-button-secondary-active: {{ mix background foreground 18% }} !important;
  --color-background-button-secondary-disabled: {{ mix background foreground 4% }} !important;
  --color-background-button-translucent: {{ mix background foreground 8% }} !important;
  --color-background-button-translucent-active: {{ mix background foreground 18% }} !important;
  --color-background-selected: {{ mix background foreground 18% }} !important;
  --color-background-tag: {{ mix background foreground 12% }} !important;
  --color-background-kbd: {{ mix background foreground 12% }} !important;
  --color-background-menu-badge: {{ mix background foreground 12% }} !important;
  --color-background-scrollbar: {{ mix background foreground 30% }} !important;
  --color-background-scrollbar-hover: {{ mix background foreground 50% }} !important;
  --color-glass-surface: {{ background }} !important;
  --color-glass-container: {{ mix background foreground 6% }} !important;
  --audio-bar-bg: {{ mix background foreground 6% }} !important;
  --audio-bar-border: {{ mix background foreground 20% }} !important;
  --prefs-well: {{ dark_background }} !important;

  /* Lines */
  --appearance-color-border: {{ mix background foreground 18% }} !important;
  --appearance-color-border-secondary: {{ mix background foreground 12% }} !important;
  --appearance-color-border-tertiary: {{ mix background foreground 10% }} !important;
  --appearance-color-border-emphasis: {{ mix background foreground 60% }} !important;
  --color-outline: {{ mix background foreground 30% }} !important;
  --color-border-translucent: {{ mix background foreground 12% }} !important;
  --color-border-translucent-strong: {{ mix background foreground 18% }} !important;
  --color-border-translucent-weak: {{ mix background foreground 8% }} !important;
  --color-border-button-secondary: {{ mix background foreground 20% }} !important;

  /* Accent */
  --main-light-bg-fill-main: {{ accent }} !important;
  --main-light-bg-fill-main-pressed: {{ mix accent foreground 20% }} !important;
  --main-light-bg-fill-main-disabled: {{ mix background accent 45% }} !important;
  --main-light-bg-fill-main-muted: {{ mix background accent 14% }} !important;
  --main-light-bg-fill-main-muted-pressed: {{ mix background accent 24% }} !important;
  --main-light-bg-surface-main: {{ mix background accent 10% }} !important;
  --main-light-border: {{ mix background accent 45% }} !important;
  --main-light-border-emphasis: {{ accent }} !important;
  --main-light-text: {{ accent }} !important;
  --main-light-text-disabled: {{ mix background accent 50% }} !important;
  --main-light-text-on-main: {{ background }} !important;
  --main-dark-bg-fill-main: {{ accent }} !important;
  --main-dark-bg-fill-main-pressed: {{ mix accent foreground 20% }} !important;
  --main-dark-bg-fill-main-disabled: {{ mix background accent 45% }} !important;
  --main-dark-bg-fill-main-muted: {{ mix background accent 14% }} !important;
  --main-dark-bg-fill-main-muted-pressed: {{ mix background accent 24% }} !important;
  --main-dark-bg-surface-main: {{ mix background accent 10% }} !important;
  --main-dark-border: {{ mix background accent 45% }} !important;
  --main-dark-border-emphasis: {{ accent }} !important;
  --main-dark-text: {{ accent }} !important;
  --main-dark-text-disabled: {{ mix background accent 50% }} !important;
  --main-dark-text-on-main: {{ background }} !important;
  --color-primary: {{ accent }} !important;
  --color-brand: {{ accent }} !important;
  --gradient-brand: {{ accent }} !important;
  --color-on-primary-rgb: from {{ background }} r g b !important;
  --color-outline-variant: {{ mix background accent 45% }} !important;
  --color-highlight-reaction: {{ mix background accent 24% }} !important;
  --color-background-button-primary: {{ accent }} !important;
  --color-background-button-primary-active: {{ mix accent foreground 20% }} !important;
  --color-background-button-primary-disabled: {{ mix background accent 45% }} !important;
  --color-background-selected-primary: {{ mix background accent 30% }} !important;
  --color-background-menu-option-hover: {{ mix background accent 30% }} !important;
  --checkbox-style-bg-selected: {{ accent }} !important;
  --toggle-accent: {{ accent }} !important;
  --app-focus-ring: {{ accent }} !important;
  --theme-accent: {{ accent }} !important;
  --theme-accent-fill: {{ mix background accent 14% }} !important;

  /* Status */
  --color-text-danger: {{ red }} !important;
  --color-text-success: {{ green }} !important;
  --color-text-info: {{ blue }} !important;
  --appearance-color-text-danger: {{ red }} !important;
  --appearance-color-bg-fill-danger: {{ red }} !important;
  --appearance-color-text-on-danger: {{ background }} !important;
  --appearance-color-bg-fill-warning: {{ yellow }} !important;
  --appearance-color-text-on-warning: {{ background }} !important;
  --color-background-button-danger: {{ red }} !important;
  --color-delete: {{ red }} !important;
  --color-pin: {{ yellow }} !important;

  /* Greys, from background to foreground */
  --color-base-gray-10: {{ background }} !important;
  --color-base-gray-20: {{ mix background foreground 3% }} !important;
  --color-base-gray-30: {{ mix background foreground 5% }} !important;
  --color-base-gray-40: {{ mix background foreground 8% }} !important;
  --color-base-gray-50: {{ mix background foreground 11% }} !important;
  --color-base-gray-60: {{ mix background foreground 14% }} !important;
  --color-base-gray-70: {{ mix background foreground 18% }} !important;
  --color-base-gray-80: {{ mix background foreground 26% }} !important;
  --color-base-gray-85: {{ mix background foreground 33% }} !important;
  --color-base-gray-90: {{ mix background foreground 42% }} !important;
  --color-base-gray-100: {{ mix background foreground 55% }} !important;
  --color-base-gray-110: {{ mix background foreground 75% }} !important;
  --color-base-gray-120: {{ foreground }} !important;
  --color-base-gray-130: {{ foreground }} !important;

  /* Overlays */
  --appearance-alpha-1: rgb({{ foreground_rgb }}, 0.01) !important;
  --appearance-alpha-2: rgb({{ foreground_rgb }}, 0.02) !important;
  --appearance-alpha-3: rgb({{ foreground_rgb }}, 0.03) !important;
  --appearance-alpha-5: rgb({{ foreground_rgb }}, 0.05) !important;
  --appearance-alpha-6: rgb({{ foreground_rgb }}, 0.06) !important;
  --appearance-alpha-8: rgb({{ foreground_rgb }}, 0.08) !important;
  --appearance-alpha-10: rgb({{ foreground_rgb }}, 0.1) !important;
  --appearance-alpha-15: rgb({{ foreground_rgb }}, 0.15) !important;
  --appearance-alpha-20: rgb({{ foreground_rgb }}, 0.2) !important;
  --appearance-alpha-30: rgb({{ foreground_rgb }}, 0.3) !important;
  --appearance-alpha-40: rgb({{ foreground_rgb }}, 0.4) !important;
  --appearance-alpha-50: rgb({{ foreground_rgb }}, 0.5) !important;
  --appearance-alpha-60: rgb({{ foreground_rgb }}, 0.6) !important;
  --appearance-alpha-70: rgb({{ foreground_rgb }}, 0.7) !important;
  --appearance-alpha-80: rgb({{ foreground_rgb }}, 0.8) !important;
  --appearance-alpha-90: rgb({{ foreground_rgb }}, 0.9) !important;
  --appearance-alpha-95: rgb({{ foreground_rgb }}, 0.95) !important;
  --appearance-alpha-inverse-1: rgb({{ background_rgb }}, 0.01) !important;
  --appearance-alpha-inverse-2: rgb({{ background_rgb }}, 0.02) !important;
  --appearance-alpha-inverse-3: rgb({{ background_rgb }}, 0.03) !important;
  --appearance-alpha-inverse-5: rgb({{ background_rgb }}, 0.05) !important;
  --appearance-alpha-inverse-6: rgb({{ background_rgb }}, 0.06) !important;
  --appearance-alpha-inverse-8: rgb({{ background_rgb }}, 0.08) !important;
  --appearance-alpha-inverse-10: rgb({{ background_rgb }}, 0.1) !important;
  --appearance-alpha-inverse-15: rgb({{ background_rgb }}, 0.15) !important;
  --appearance-alpha-inverse-20: rgb({{ background_rgb }}, 0.2) !important;
  --appearance-alpha-inverse-30: rgb({{ background_rgb }}, 0.3) !important;
  --appearance-alpha-inverse-40: rgb({{ background_rgb }}, 0.4) !important;
  --appearance-alpha-inverse-50: rgb({{ background_rgb }}, 0.5) !important;
  --appearance-alpha-inverse-60: rgb({{ background_rgb }}, 0.6) !important;
  --appearance-alpha-inverse-70: rgb({{ background_rgb }}, 0.7) !important;
  --appearance-alpha-inverse-80: rgb({{ background_rgb }}, 0.8) !important;
  --appearance-alpha-inverse-90: rgb({{ background_rgb }}, 0.9) !important;
  --appearance-alpha-inverse-95: rgb({{ background_rgb }}, 0.95) !important;

  /* Flat, as the shell */
  --shadows-base-xl: none !important;
  --shadows-base-sm: none !important;
  --shadows-menu: 0 0 0 2px {{ foreground }} !important;
}

/* Text set in a fixed family, apart from emoji and icon fonts. */
html, body, button, input, textarea, select { font-family: var(--font-family); }
html, body { background: {{ background }} !important; }
::selection { background: {{ selection }}; color: {{ foreground }}; }

/* Beeper fixes white text on these accent surfaces. */
.login-submit, .styled-inputs button.primary, .dialog-container button.confirm, .feedback-button button,
.bridge-name .bridge-type, .bubble-mode .is-sender .read-more-button,
[class*="PollCreator-module__sendButton"], [class*="TextAreaAutocomplete-module__selected"] {
  color: {{ background }} !important;
}
[class*="BrandButton-module__primary"], [class*="BrandButton-module__danger"] {
  --brand-button-foreground: {{ background }} !important;
}
