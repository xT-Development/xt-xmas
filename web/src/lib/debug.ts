// Detects plain-browser dev mode (pnpm dev), where there is no FiveM CEF frame.
export const isEnvBrowser = (): boolean => !window.invokeNative
