"use client";

import { useEffect } from "react";
import { FiMinus, FiPlus } from "react-icons/fi";

const storageKey = "truss-doc-text-scale";

function applyScale(next: number) {
  const scale = Math.max(1, Math.min(1.5, Math.round(next * 10) / 10));
  document.documentElement.style.setProperty("--doc-scale", String(scale));
  window.localStorage.setItem(storageKey, String(scale));
}

export function ReadingZoom() {
  useEffect(() => {
    const saved = Number(window.localStorage.getItem(storageKey));
    if (saved >= 1 && saved <= 1.5) {
      document.documentElement.style.setProperty("--doc-scale", String(saved));
    }
  }, []);

  return (
    <div className="reading-zoom" aria-label="Documentation text size">
      <span>Text size</span>
      <div>
        <button
          type="button"
          aria-label="Decrease documentation text size"
          title="Decrease text size"
          onClick={() => {
            const current = Number(getComputedStyle(document.documentElement).getPropertyValue("--doc-scale")) || 1;
            applyScale(current - 0.1);
          }}
        >
          <FiMinus aria-hidden="true" />
          <span>A</span>
        </button>
        <button
          type="button"
          aria-label="Increase documentation text size"
          title="Increase text size"
          onClick={() => {
            const current = Number(getComputedStyle(document.documentElement).getPropertyValue("--doc-scale")) || 1;
            applyScale(current + 0.1);
          }}
        >
          <span>A</span>
          <FiPlus aria-hidden="true" />
        </button>
      </div>
    </div>
  );
}
