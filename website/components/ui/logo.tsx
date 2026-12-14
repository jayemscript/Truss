import Image from "next/image";

export function TrussLogo() {
  return (
    <span className="logo-lockup ">
      <Image
        className="logo-mark"
        src="/logo-png.png"
        alt=""
        width={1024}
        height={1024}
      />
      <span>
        truss<span className="logo-period">.</span>
      </span>
    </span>
  );
}
