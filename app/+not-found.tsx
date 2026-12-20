import { Link } from 'expo-router';
import { Pressable, StyleSheet, Text } from 'react-native';

import { Screen } from '../src/components/Screen';
import { theme } from '../src/theme';

export default function NotFoundScreen() {
  return (
    <Screen title="Halaman nggak ketemu">
      <Link href="/" asChild>
        <Pressable
          accessibilityRole="link"
          style={({ pressed }) => [styles.link, pressed && styles.pressed]}
        >
          <Text style={styles.linkText}>Balik ke beranda</Text>
        </Pressable>
      </Link>
    </Screen>
  );
}

const styles = StyleSheet.create({
  link: {
    minHeight: theme.touchMin,
    minWidth: theme.touchMin,
    alignSelf: 'flex-start',
    justifyContent: 'center',
    paddingHorizontal: theme.spacing(2),
  },
  pressed: { opacity: 0.6 },
  linkText: {
    fontSize: 18,
    lineHeight: 27,
    fontWeight: '600',
    color: theme.colors.primary,
  },
});
