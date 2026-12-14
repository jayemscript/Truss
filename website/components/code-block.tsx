import { codeToHtml } from "shiki";
import { CopyButton } from "@/components/copy-button";
const languages = [
  "rust",
  "bash",
  "powershell",
  "json",
  "toml",
  "text",
  "http",
];
async function highlight(code: string, lang: string) {
  "use cache";
  return codeToHtml(code, {
    lang,
    // Code panels stay dark in both site themes, so use a matching palette
    // instead of applying light-theme token colors to a dark background.
    theme: "github-dark",
  });
}
export async function Code({
  code,
  language = "bash",
}: {
  code: string;
  language?: string;
}) {
  const lang = languages.includes(language.toLowerCase())
    ? language.toLowerCase()
    : "text";
  const html = await highlight(code, lang);
  return (
    <div className="code-block">
      <div className="code-header">
        <span>{language}</span>
        <CopyButton code={code} />
      </div>
      <div
        className="code-inner overflow-x-auto p-5 text-sm leading-7 [&_pre]:m-0 [&_pre]:bg-transparent"
        dangerouslySetInnerHTML={{ __html: html }}
      />
    </div>
  );
}
