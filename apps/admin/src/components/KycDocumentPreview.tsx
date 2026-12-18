import { useEffect, useState } from "react";
import { fetchKycDocumentUrl } from "../api/kyc";

const DOCUMENT_TYPE_LABELS: Record<string, string> = {
  address_proof: "Address proof",
  identity_proof: "Identity proof",
  other: "Other",
};

export function kycDocumentTypeLabel(type: string | null): string {
  if (!type) {
    return "Document";
  }
  return DOCUMENT_TYPE_LABELS[type] ?? type;
}

export function KycDocumentPreview({
  userId,
  documentKey,
}: {
  userId: string;
  documentKey: string;
}) {
  const [src, setSrc] = useState<string | null>(null);
  const [failed, setFailed] = useState(false);
  const isPdf = documentKey.toLowerCase().endsWith(".pdf");

  useEffect(() => {
    let objectUrl: string | null = null;
    let cancelled = false;
    setSrc(null);
    setFailed(false);

    void fetchKycDocumentUrl(userId).then((url) => {
      if (cancelled) {
        if (url) URL.revokeObjectURL(url);
        return;
      }
      if (!url) {
        setFailed(true);
        return;
      }
      objectUrl = url;
      setSrc(url);
    });

    return () => {
      cancelled = true;
      if (objectUrl) {
        URL.revokeObjectURL(objectUrl);
      }
    };
  }, [userId, documentKey]);

  if (failed) {
    return <span className="error">Document file not found</span>;
  }

  if (!src) {
    return <span className="muted">Loading document…</span>;
  }

  return (
    <div className="kyc-document">
      {isPdf ? (
        <span className="muted">PDF document</span>
      ) : (
        <a href={src} target="_blank" rel="noreferrer">
          <img
            src={src}
            alt="Uploaded KYC document"
            className="kyc-document__image"
          />
        </a>
      )}
      <a href={src} target="_blank" rel="noreferrer">
        Open full size
      </a>
    </div>
  );
}
