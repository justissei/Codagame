import { render, screen } from '@testing-library/react-native';

import Home from '../app/index';

describe('Home screen', () => {
  it('shows the welcome text', async () => {
    await render(<Home />);
    expect(screen.getByText('Halo! Ayo mulai belajar.')).toBeTruthy();
  });
});
