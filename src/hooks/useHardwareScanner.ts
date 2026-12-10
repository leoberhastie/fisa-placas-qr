import { useEffect, useRef } from 'react';

interface UseHardwareScannerOptions {
  enabled: boolean;
  /** While locked (modal open, panels open) scans are ignored. */
  locked: boolean;
  onScan: (text: string) => void;
}

const CHAR_GAP_MS = 60;
const MIN_LENGTH = 4;
const MAX_BUFFER = 600;

/**
 * Listens for keyboard input from a HID barcode/QR scanner (wedge mode).
 * Scanners "type" the code very fast and finish with Enter; human typing
 * is slower, so only fast uninterrupted sequences are treated as scans.
 */
export function useHardwareScanner({ enabled, locked, onScan }: UseHardwareScannerOptions) {
  const bufferRef = useRef('');
  const lastCharAtRef = useRef(0);
  const onScanRef = useRef(onScan);

  useEffect(() => {
    onScanRef.current = onScan;
  }, [onScan]);

  useEffect(() => {
    if (!enabled) return;

    const flush = () => {
      const text = bufferRef.current.trim();
      bufferRef.current = '';
      if (text.length >= MIN_LENGTH) onScanRef.current(text);
    };

    const handleKey = (event: KeyboardEvent) => {
      if (locked) return;
      const target = event.target as HTMLElement | null;
      if (target && (target.tagName === 'INPUT' || target.tagName === 'TEXTAREA' || target.isContentEditable)) return;

      const now = Date.now();
      if (now - lastCharAtRef.current > CHAR_GAP_MS && bufferRef.current) {
        bufferRef.current = '';
      }
      lastCharAtRef.current = now;

      if (event.key === 'Enter') {
        if (bufferRef.current) {
          event.preventDefault();
          flush();
        }
        return;
      }
      if (event.key.length === 1) {
        if (bufferRef.current.length >= MAX_BUFFER) bufferRef.current = '';
        bufferRef.current += event.key;
      }
    };

    window.addEventListener('keydown', handleKey, true);
    return () => {
      window.removeEventListener('keydown', handleKey, true);
      bufferRef.current = '';
    };
  }, [enabled, locked]);
}
