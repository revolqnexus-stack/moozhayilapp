import { Router } from "express";
import {
  accessibilityPageHtml,
  accountDeletionPageHtml,
  landingPageHtml,
  privacyPageHtml,
  productsPageHtml,
  termsPageHtml,
} from "./legal_pages";

export const legalRouter = Router();

legalRouter.get("/", (_req, res) => {
  res.type("html").send(landingPageHtml());
});

legalRouter.get("/products", (_req, res) => {
  res.type("html").send(productsPageHtml());
});

legalRouter.get("/privacy", (_req, res) => {
  res.type("html").send(privacyPageHtml());
});

legalRouter.get("/terms", (_req, res) => {
  res.type("html").send(termsPageHtml());
});

legalRouter.get("/accessibility", (_req, res) => {
  res.type("html").send(accessibilityPageHtml());
});

// Public "how to delete your account" URL for Play Console / App Store.
legalRouter.get("/account-deletion", (_req, res) => {
  res.type("html").send(accountDeletionPageHtml());
});
