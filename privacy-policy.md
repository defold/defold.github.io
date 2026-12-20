---
layout: text
title: Defold Privacy Policy
description: How the Defold Foundation handles personal data on the website, forum and cloud build servers and in reports from the Defold Editor.
last_modified_at: 2026-12-20
---

## PRIVACY POLICY FOR OUR SERVICES


**This overview provides a short explanation of the Privacy Policy connected to using our Services. This Privacy Policy relates to Developers, Community Account users and anyone else who visits our Website or uses our Services. To develop games using Defold and to use our Website and Services you are required to read, understand and agree to the full Privacy Policy below.**

**We save information relating to your user account** - To provide our Services and communicate with you, we need to store and process information about you.

**We might gather crash-logs to help fix problems** - We may gather anonymous data about crashes and problems in the Defold Editor to identify bugs and issues.

**We might change things** – This Policy is subject to change at times. We will try to let you know of any significant changes that are made.

**Defined Terms**

## Defold Privacy Policy

**Revised {{ page.last_modified_at | date: "%-d %B %Y" }}** · [Changes to this policy](#changes-to-this-policy)

**Previous versions** · [3 June 2021](/privacy-policy-2021-06-03/) · [15 November 2020](/privacy-policy-2020-11-15/) · [14 June 2020](/privacy-policy-2020-06-14/)

### Overview

* You can download Defold, make games and read public forum posts without an account.
* **Analytics today.** Our [website](#website-and-cookies) and the [Defold Editor](#defold-editor) automatically collect usage data without asking for your consent first.
* The Editor also starts error reporting automatically. Analytics and error reports share an identifier that can link activity across sessions.
* [Public forum posts](#community-forum) may stay visible after your account closes.
* Our [cloud build service](#cloud-builds) uses your files to build your project and report errors.
* Email [info@defold.se](mailto:info@defold.se) to [exercise your privacy rights](#your-rights), even if you’ve never had an account.

**Future updates.** We plan to add a choice to our website and tools so analytics starts only after you agree. This choice isn’t available yet.

**Consent is separate.** Using Defold or accepting the [Terms of Service](/terms-and-conditions/) or [Community Terms](/community-terms/) doesn’t give us consent to process personal data. For uses that rely on consent, such as sending newsletters, we’ll ask separately for each purpose and explain how to withdraw it.

See [why we use data and how long we keep it](#why-we-use-data-and-how-long-we-keep-it).

### Who we are and what this policy covers

**Stiftelsen Defold Foundation** (Swedish registration number 802481-5162) is the data controller when we decide how and why to use your personal data. Contact us at [info@defold.se](mailto:info@defold.se) or PO Box 6034, 129 06 Hägersten, Sweden.

Our [Terms of Service](/terms-and-conditions/#defined-terms) define our Services as [defold.com](https://defold.com/), the [Community Forum](https://forum.defold.com/), our cloud build servers and other online services we run for developers. They exclude locally installed software and servers you run yourself. This policy also covers personal data we receive from the Defold Editor.

The [Defold Games Privacy Policy](/games/privacy-policy/) covers player data in games we publish. For other games, check the developer’s policy.

### Website and cookies

**Web requests.** GitHub Pages hosts our website. Each Service’s host receives your IP address, requested URL, request time and browser type. URLs can include search terms. We use these details to deliver the Service, diagnose faults and investigate abuse.

**Preferences and sign-in.** Your browser saves your light or dark theme in local storage as `defold-theme` until you change or clear it. Forum cookies keep you signed in. Clearing site data can reset preferences and sign you out.

**Analytics.** When you open a page that uses our standard layout, it loads Google Analytics and Google Tag Manager without a consent prompt. The forum also loads a Google tag. To understand what’s useful, we may record page paths, filters, sort options, games shown or clicked, video plays and links followed on event pages.

**Embedded content.** Your browser may load fonts, thumbnails, videos or widgets from Google Fonts, YouTube, Steam and others. The newsletter form loads Brevo and Google reCAPTCHA. When this content loads, providers receive connection details such as your IP address, even if you never play a video or subscribe.

**Browser controls.** You can block or clear cookies in your browser. Your browser may still send analytics requests when cookies are blocked. Clearing cookies won’t erase data already sent. Browser settings don’t control the Editor’s identifier.

### Defold Editor

**Editor 1.14.2 starts analytics and error reporting at launch without asking first.** There’s no built-in switch to turn either off. Both use the same random client ID, which can link activity across sessions. We treat these records as personal data.

* **Google Analytics** automatically receives your client ID, language, operating system details and usage events. Events may include a session ID and record project openings, templates downloaded, screen names, language changes or error types. This tells us which features people use.
* **Sentry** can receive automatic error reports to help us diagnose faults. Reports can include the ID, time, Editor and Java versions, operating system, graphics hardware, thread details, error messages, stack traces and attached data such as file paths and project details.

**Your client ID** is stored in `.defold-analytics` in your Defold application data folder. It has no built-in expiry. If the file is missing or invalid at startup, the Editor creates a new ID. Deleting the file won’t stop reporting or erase earlier reports. Keep your ID private.

**Reporting a bug on GitHub.** The Editor can queue a Sentry report before the error dialog appears. Choosing **Report** opens a separate GitHub issue form. GitHub receives the prefilled details immediately, including version and system information and any Sentry event ID. Review the draft before posting publicly. [Privacy requests](#your-rights) don’t require an issue.

**Updates.** The Editor checks your release channel for updates and can fetch release notes and installation files. Our download services receive connection details with these requests.

### Community Forum

**Accounts.** To participate in our Discourse forum, register with an email verification code, Google or GitHub. Your sign-in provider may share your ID, name and email address. We use your email address, username and sign-in details to manage and secure your account and send service notices.

**Public posts** and attachments appear alongside your username. Search engines may index them and anyone can read or copy them. Remove personal details and secrets from logs, screenshots and files before posting.

The [Community Terms](/community-terms/#rights-in-your-posts) let us keep discussions available and promote Defold using public posts and attachments, even after account closure. This license preserves your data protection rights and doesn’t give us consent to use personal data in ads. We need separate permission where required, for example to feature your name or photo.

**Private messages** go to the participants. Moderators may see a reported message. The license for public posts excludes private messages.

**Moderation.** We use flags, reports, relevant content and moderation records to investigate concerns and review decisions. The forum may automatically hide posts with enough flags. Moderators can review and restore them. You can [request a review](/community-terms/#reports-and-reviews).

**Closing your account.** [Email us](mailto:info@defold.se) or use the delete option in your settings if available. After at least **180 days** of inactivity, we may suspend or delete your account. We give at least **three months’ notice** by email before deleting it for inactivity.

[Account closure](/community-terms/#closing-your-account) leaves your [Defold License](/license/) rights intact. Posts may stay public to keep discussions readable. You can request post removal or data erasure without closing your account.

**Hosting and backups.** Hetzner hosts and stores forum data. Bunny CDN delivers uploads and site files. Amazon Simple Email Service handles forum emails and delivery failure notices. Our backup configuration keeps 14 daily snapshots of forum backup archives and mirrors them to Google Cloud Storage. Archives can contain older data, so deleted accounts and posts may remain in backups beyond 14 days.

### Cloud builds

Our build service, Extender, receives the target platform, SDK version and file details from the Editor or our command-line tool Bob. Inputs may include native extension source code, libraries, manifests, resources and settings. Extender checks paths and file hashes to avoid uploading files already cached.

We process these files to run the build and return the result or explain an error. File contents, paths, logs and results can contain personal data. Restricted platforms may require credentials. [Sending files for a build](/terms-and-conditions/#4-ownership-of-your-games) gives us no right to publish them or use them for promotion.

**Each copy has its own retention rules.** Actual deletion can take longer than the periods below.

* **Working files.** The server normally removes temporary files when a job finishes or fails.
* **Results and errors.** By default, Extender checks for expired results about every 20 seconds. A result directory, including downloadable error output, becomes eligible for deletion 20 minutes after its last change.
* **Cached uploads.** Extender can cache files before a build starts, even if it later fails. The default minimum size is 64 KiB. Production settings use Google Cloud Storage in the EU. Files become eligible for deletion after four days. A cache lookup can restart that period. Replaced versions become eligible one day after replacement.
* **Service logs.** Logs can include the job ID, platform, SDK version, request address, IP address and error details. Result and cache expiry rules don’t apply to logs.

If you choose another build server, its operator handles the files you send there.

### Support, submissions and newsletters

* **Support and feedback.** We use contact details, messages and attachments to investigate and reply. We may use suggestions to improve Defold under [section 18 of the Terms of Service](/terms-and-conditions/#18-feedback).
* **Asset Portal and Games Showcase.** GitHub receives your form details when the prefilled issue opens. Publishing it makes your submission and GitHub username public. Listings may show author or developer names and links.
* **CodePad.** Choosing **Share** puts a compressed copy of your code in the link. Anyone with the link can read it. Remove personal data and secrets first.
* **Donations.** Our links take you to GitHub Sponsors, Patreon or PayPal. If you choose public credit, we may show your name, link or logo on our website or a sponsor badge on the forum.
* **Newsletter.** Signing up is optional. The form sends your email address to Brevo and uses Google reCAPTCHA to block automated submissions. Unsubscribe in any newsletter or [email us](mailto:info@defold.se). We may still send necessary account, security and service notices.

### Why we use data and how long we keep it

The [General Data Protection Regulation (GDPR)](https://eur-lex.europa.eu/eli/reg/2016/679/oj/eng/) requires a legal basis for each use of personal data.

* **Contract.** We need certain details to provide the service you requested under our agreement. Without them, we can’t create your account or run your build.
* **Legitimate interest.** We can rely on a legitimate interest only if your interests and rights don’t override it. When we contract with your organisation, we rely on our legitimate interest in providing the service to that organisation.
* **Consent.** You agree to a specific use and can withdraw consent at any time.
* **Legal obligation.** The law requires us to use the data.

{% comment %}
Before publication, add rows for Website and forum analytics, Editor events, Sentry
reports and third-party embeds. Record the approved GDPR basis and provider retention
for each. Do not list the planned opt-in as a current legal basis. The lifetime of
the local ID does not establish how long providers keep the data.
{% endcomment %}

| What we do | Legal basis | How long we keep the data |
| --- | --- | --- |
| Deliver and secure Services, including downloads | Legitimate interest in reliable, secure Services | We keep logs as long as needed to detect faults and abuse and investigate incidents. |
| Manage accounts, deliver messages and send service notices | Contract | Account details while your account is open. Other participants may keep messages after closure. |
| Keep discussions readable | Legitimate interest in preserving shared knowledge | While public posts contribute to the discussion, subject to removal requests and applicable law. |
| Investigate reports and review moderation decisions | Legitimate interest in protecting users | Through review and any follow-up needed to address repeated abuse. |
| Run your builds | Contract | See [working files, results and caches](#cloud-builds). |
| Answer requests and review feedback | Legitimate interest in supporting users and improving Defold | Until we resolve the issue or review the suggestion and finish any follow-up. |
| Review and publish submissions on GitHub and our website | Legitimate interest in maintaining community listings | During review and while listed. Public GitHub issues and repository history may remain. |
| Identify you in ads or give you public donor credit | Consent | Until the agreed use ends or you withdraw consent, whichever comes first. |
| Send newsletters through Brevo | Consent | Until you unsubscribe. |
| Honour objections to direct marketing | Legal obligation | Only the details needed to prevent further marketing while we run the mailing list. |
| Handle privacy requests and binding demands from authorities | Legal obligation | As long as the law requires. |
{: .compact }

We may keep necessary records longer to meet legal obligations or for our legitimate interest in establishing, pursuing or defending legal claims. We limit this to the time needed. We may keep statistics that no longer identify anyone.

### Sharing, security and international transfers

We use technical and organisational safeguards against loss, alteration, unauthorised access and disclosure. Providers working on our behalf must follow our instructions. GitHub, sign-in providers and payment platforms explain their own use of data in their privacy policies.

Our configuration routes build requests through Google Cloud in Belgium to Hetzner in Germany or separate macOS builders. Hetzner hosts the forum in Germany. The build cache and Google Cloud copy of forum backups are configured for EU storage.

{% comment %}
Add the verified non-EEA destinations and transfer mechanism for each provider here.
An EU storage location alone establishes neither the location of support access
nor the safeguards for processing elsewhere.
{% endcomment %}

Providers may access or process data outside the European Economic Area (EEA). Each transfer needs a legal basis, such as a European Commission adequacy decision covering the recipient or the Commission’s standard contractual clauses with any necessary extra safeguards. [Email us](mailto:info@defold.se) for the destinations and a copy of the safeguards that apply.

### Your rights

Email [info@defold.se](mailto:info@defold.se) or write to [our postal address](#who-we-are-and-what-this-policy-covers). Tell us which Service or record you mean. If we have reasonable doubts about your identity, we may ask for the details needed to verify it.

#### Your right to object

* **Direct marketing.** You can object at any time. We’ll stop using your data for direct marketing.
* **Legitimate interests.** You can object at any time for reasons specific to your situation. We’ll stop unless we need the data for legal claims or can show compelling legitimate reasons that override your interests, rights and freedoms.

#### Other rights

* **Access and correction.** Ask what data we hold about you, get a copy and have us correct inaccurate or incomplete details.
* **Deletion and restriction.** Ask us to delete data or limit its use where the GDPR allows. We may need to keep legally required records.
* **Portability.** For automated processing based on consent or contract, you can get the data you provided in a structured, commonly used, machine-readable format. Where technically feasible, you can have us send it directly to another controller.
* **Consent.** You can withdraw consent at any time, as easily as you gave it. This doesn’t affect the lawfulness of earlier processing.

#### How we respond

Requests are normally free. We respond without undue delay, within **one month** of receipt. If the number or complexity of requests makes an extension necessary, we may take up to two extra months. We’ll explain why within the first month. If we refuse a request, we’ll explain why and how to challenge it.

You can complain directly to the [Swedish Authority for Privacy Protection (IMY)](https://www.imy.se/en/complaint) or another competent data protection authority, including where you live, work or believe a violation occurred. You can also go to court.

This policy, the Terms of Service and the Community Terms leave all mandatory GDPR rights intact, including the right to compensation under Article 82 when its conditions are met.

### Changes to this policy

We date each revision and keep earlier versions available on our website. For material changes, we’ll explain the change, why we’re making it, when it takes effect and your options. Where practicable, we aim to give at least **30 days’ advance notice** on our website, through the affected Service or by email. The Terms of Service and Community Terms follow [their own notice process](/terms-and-conditions/#13-changes-to-these-terms).

Before using your data for a new purpose, we’ll explain that purpose and get fresh consent where required. Updating this policy doesn’t give us consent.
