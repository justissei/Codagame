export const theme = {
  colors: {
    bg: '#FFFFFF',
    text: '#1F2328',
    primary: '#0B5FFF',
    muted: '#57606A',
  },
  spacing: (n: number) => n * 8,
  touchMin: 44,
  maxContentWidth: 720,
} as const;
