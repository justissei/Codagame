import { fireEvent, renderRouter, screen } from 'expo-router/testing-library';

import { theme } from '../src/theme';

describe('placeholder routes', () => {
  const cases: [string, string][] = [
    ['/path', 'Peta jalur'],
    ['/settings', 'Pengaturan'],
    ['/lesson/abc', 'Pelajaran abc'],
    ['/lesson/abc/done', 'Selesai!'],
    ['/project/html-basics', 'Mini proyek html-basics'],
    ['/reward/html-basics', 'Kotak hadiah'],
    ['/auth', 'Masuk'],
  ];

  it.each(cases)('%s shows "%s"', async (url, text) => {
    await renderRouter('./app', { initialUrl: url });
    expect(await screen.findByText(text)).toBeTruthy();
  });

  it('unknown route shows not-found with a link home', async () => {
    await renderRouter('./app', { initialUrl: '/abc' });
    expect(await screen.findByText('Halaman nggak ketemu')).toBeTruthy();
    const link = screen.getByRole('link', { name: 'Balik ke beranda' });
    expect(link).toBeTruthy();
    await fireEvent.press(link);
    expect(await screen.findByText('Halo! Ayo mulai belajar.')).toBeTruthy();
  });
});

describe('theme', () => {
  it('keeps touch targets at least 44', () => {
    expect(theme.touchMin).toBe(44);
  });
});
