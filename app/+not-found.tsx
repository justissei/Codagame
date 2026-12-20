import { Link } from 'expo-router';
import { StyleSheet } from 'react-native';

import { Screen } from '../src/components/Screen';
import { theme } from '../src/theme';

export default function NotFoundScreen() {
  return (
    <Screen title="Halaman nggak ketemu">
      <Link href="/" style={styles.link}>
        Balik ke beranda
      </Link>
    </Screen>
  );
}

const styles = StyleSheet.create({
  link: {
    minHeight: theme.touchMin,
    paddingVertical: theme.spacing(1.5),
    fontSize: 18,
    fontWeight: '600',
    color: theme.colors.primary,
  },
});
