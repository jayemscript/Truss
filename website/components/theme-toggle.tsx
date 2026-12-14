"use client";

import { useTheme } from "next-themes";
import { useEffect, useRef, useState } from "react";
import { FiCheck, FiMonitor, FiMoon, FiSun } from "react-icons/fi";

const themes = [
  { value: "system", label: "System", Icon: FiMonitor },
  { value: "light", label: "Light", Icon: FiSun },
  { value: "dark", label: "Dark", Icon: FiMoon },
] as const;

export function ThemeToggle() {
  const { setTheme, theme } = useTheme();
  const [open, setOpen] = useState(false);
  const pickerRef = useRef<HTMLDivElement>(null);
  const selected = themes.find((item) => item.value === theme) ?? themes[0];
  const SelectedIcon = selected.Icon;

  useEffect(() => {
    if (!open) return;
    const closeOnOutsideClick = (event: PointerEvent) => {
      if (!pickerRef.current?.contains(event.target as Node)) setOpen(false);
    };
    document.addEventListener("pointerdown", closeOnOutsideClick);
    return () => document.removeEventListener("pointerdown", closeOnOutsideClick);
  }, [open]);

  return (
    <div ref={pickerRef} className="theme-picker" onKeyDown={(event) => {
      if (event.key === "Escape") setOpen(false);
    }}>
      <button
        className="theme-trigger"
        type="button"
        aria-label={`Color theme: ${selected.label}`}
        aria-haspopup="true"
        aria-controls="theme-options"
        aria-expanded={open}
        onClick={() => setOpen(!open)}
      >
        <SelectedIcon aria-hidden="true" size={16} />
      </button>
      {open && (
        <div className="theme-menu" id="theme-options" aria-label="Choose a color theme">
          <span className="theme-menu-label">APPEARANCE</span>
          {themes.map(({ value, label, Icon }) => (
            <button
              key={value}
              className="theme-option"
              type="button"
              aria-pressed={theme === value}
              onClick={() => {
                setTheme(value);
                setOpen(false);
              }}
            >
              <Icon aria-hidden="true" size={15} />
              <span>{label}</span>
              {theme === value && <FiCheck className="theme-check" aria-hidden="true" size={14} />}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
