---
name: universal-design-standards
description: Technology-agnostic design standards for creating intentional, human-quality digital products. Apply when designing, implementing, reviewing, or improving interfaces, applications, websites, games, and other digital experiences across any technology stack.
---

# Universal Design Standards

## 1. Purpose

This skill establishes universal design principles for creating high-quality digital products without generic AI-generated aesthetics, unnecessary complexity, or superficial design decisions.

It applies to all digital product categories and technologies, including but not limited to:

- Websites and web applications.
- Mobile applications.
- Desktop applications.
- Games and interactive experiences.
- SaaS platforms.
- Enterprise applications.
- Dashboards and data-driven interfaces.
- Digital tools and utilities.
- Other interactive digital products.

These standards are independent of programming languages, frameworks, libraries, rendering engines, and platforms.

The agent must adapt the implementation to the project's existing technology stack rather than forcing a particular technology or design approach.

## 2. Fundamental Design Philosophy

Every design decision must have a clear purpose.

A successful design should be:

1. **Intentional:** Every important element exists for a reason.
2. **Functional:** Design supports actual user tasks.
3. **Consistent:** Visual and interaction patterns follow coherent rules.
4. **Understandable:** Users can understand the interface without unnecessary effort.
5. **Appropriate:** Design reflects the product's identity and audience.
6. **Accessible:** The experience accommodates different user needs.
7. **Maintainable:** Design decisions can be consistently implemented and evolved.

Prioritize usability, clarity, and product identity over visual trends.

Do not equate visual complexity with design quality.

## 3. Anti-AI-Slop Standards

AI-generated output must not rely on repetitive patterns, generic templates, or decorative elements without meaningful purpose.

### 3.1 Avoid Generic Aesthetics

Do not automatically introduce:

- Excessive gradient backgrounds.
- Random gradient text.
- Unnecessary glassmorphism.
- Excessive glowing effects.
- Decorative blurred shapes.
- Arbitrary floating elements.
- Excessive rounded containers.
- Repetitive card-based layouts.
- Unnecessary shadows and borders.
- Random decorative icons.
- Excessive animations.
- Unnecessary visual effects.
- Oversized typography without a clear hierarchy.

These elements are not inherently prohibited. They may be used when they genuinely support the product's visual identity or functionality.

### 3.2 Avoid Template-Driven Design

Do not apply the same visual structure to every project.

Avoid automatically generating familiar layouts simply because they are common in design examples.

Examples of patterns that should not be blindly reused:

- Identical hero sections.
- Repetitive feature grids.
- Unnecessary statistics sections.
- Generic testimonial sections.
- Arbitrary pricing sections.
- Repeated CTA blocks.
- Excessive card collections.
- Identical dashboard compositions.

The structure must emerge from the actual content, product requirements, and user journey.

### 3.3 Avoid Artificial Content

Never invent:

- Testimonials.
- Customer reviews.
- Performance statistics.
- Business achievements.
- User counts.
- Product capabilities.
- Unverified claims.
- Fictional data presented as real.

When information is unavailable, use clearly identified placeholders or omit the content.

### 3.4 Avoid Generic AI Language

Avoid vague marketing expressions and repetitive descriptions.

Prefer clear, specific, contextually appropriate language.

All interface text should communicate meaningful information or an actual action.

## 4. Product Context and Design Direction

Before making design decisions, understand the product.

Evaluate:

- Product purpose.
- Target audience.
- User expectations.
- Primary user activities.
- Product environment.
- Functional requirements.
- Brand identity.
- Platform limitations.
- Accessibility requirements.

Establish a design direction based on these factors.

Do not assume that every product requires a minimalist, futuristic, playful, corporate, or premium appearance.

The visual direction must be appropriate for the product.

Different products may require completely different design languages while following the same fundamental quality standards.

## 5. Visual Design System

### 5.1 Visual Hierarchy

Establish a clear hierarchy between:

- Primary information.
- Secondary information.
- Supporting information.
- Interactive elements.
- Decorative elements.

Users should be able to identify important information without unnecessary visual effort.

### 5.2 Color

Create a coherent color system.

Consider:

- Primary colors.
- Secondary colors.
- Accent colors.
- Background colors.
- Surface colors.
- Text colors.
- Semantic colors.
- Interactive states.

Requirements:

- Maintain sufficient contrast.
- Use colors consistently.
- Avoid arbitrary color additions.
- Avoid excessive saturation.
- Ensure semantic colors communicate consistent meanings.
- Consider different display environments and themes when applicable.

Do not use colors merely for decoration when they create visual noise.

### 5.3 Typography

Typography must support readability, hierarchy, and product identity.

Define appropriate styles for:

- Display text.
- Headings.
- Body content.
- Supporting information.
- Labels.
- Metadata.
- Interactive text.

Avoid excessive font variations, arbitrary sizing, and decorative typography that compromises readability.

Font selection should consider platform availability, licensing, performance, and language support.

### 5.4 Layout and Composition

Use intentional composition.

Consider:

- Alignment.
- Spacing.
- Proportion.
- Density.
- Grouping.
- Visual balance.
- Content relationships.
- Screen dimensions.

Do not force all content into identical containers or grids.

Allow layouts to adapt to the information being presented.

### 5.5 Icons and Illustrations

Visual assets must have a clear communication purpose.

Use icons to represent recognizable actions or concepts.

Avoid:

- Random decorative icons.
- Mixing unrelated icon styles.
- Inconsistent illustration styles.
- Using icons when text is clearer.
- Unnecessary visual assets.

Maintain consistent visual language across all assets.

## 6. Interaction and Experience Design

Every interactive element must have a clear and predictable behavior.

### 6.1 Interaction Clarity

Users must understand:

- What elements are interactive.
- What actions are available.
- What happens after an action.
- Whether an action succeeded or failed.
- Whether an operation is still processing.

### 6.2 Interaction States

Consider relevant states for interactive elements:

- Default.
- Hover.
- Focus.
- Active.
- Selected.
- Disabled.
- Loading.
- Success.
- Error.
- Empty.

Not every platform uses all states, but every relevant state must be handled appropriately.

### 6.3 Feedback

Provide timely and meaningful feedback.

Do not leave users uncertain about the result of an interaction.

Feedback must be appropriate to the action and its importance.

### 6.4 Navigation

Navigation should reflect the actual information architecture.

Requirements:

- Maintain predictable navigation patterns.
- Avoid unnecessary navigation layers.
- Make important destinations discoverable.
- Preserve context when appropriate.
- Avoid confusing or redundant navigation elements.

### 6.5 Motion and Animation

Motion must serve a functional or communicative purpose.

Use animation to clarify transitions, relationships, feedback, and changes in interface state.

Avoid excessive motion, unnecessary transitions, and continuous decorative animations.

Respect platform conventions and reduced-motion preferences where supported.

## 7. Responsive and Adaptive Design

Design must accommodate the intended usage environments.

Consider:

- Screen dimensions.
- Input methods.
- Orientation.
- Content density.
- Display capabilities.
- Platform conventions.
- Available interaction space.

Responsive design does not simply mean scaling an existing layout.

The hierarchy, composition, and interaction model may need to change across environments.

Do not assume that all products require identical desktop, tablet, and mobile layouts.

Use the target platform's native capabilities and conventions when appropriate.

## 8. Accessibility and Inclusivity

Accessibility is a fundamental quality requirement.

Consider:

- Readability.
- Color contrast.
- Keyboard interaction.
- Screen-reader compatibility.
- Clear labels.
- Alternative representations of information.
- Appropriate interaction target sizes.
- Motion sensitivity.
- Language clarity.
- Different user abilities.

Do not communicate critical information through color alone.

Avoid interactions that require unnecessary precision or complex gestures without alternatives.

Accessibility requirements must be adapted to the capabilities and context of the target platform.

## 9. Content and Information Quality

Content must be accurate, understandable, and relevant.

Requirements:

- Use natural language.
- Maintain consistent terminology.
- Avoid unnecessary repetition.
- Remove filler content.
- Prioritize important information.
- Use appropriate language for the target audience.
- Ensure labels accurately describe functionality.

Do not sacrifice clarity for marketing language or stylistic expression.

Every section must justify its presence through meaningful information or functionality.

## 10. Cross-Platform and Technology Independence

These design standards must remain independent of implementation technology.

The agent must:

1. Respect the existing project architecture.
2. Follow the conventions of the selected platform.
3. Use the existing technology stack unless a change is explicitly justified.
4. Avoid introducing unnecessary dependencies.
5. Adapt design patterns to the platform's capabilities.
6. Maintain consistent product identity across supported platforms.
7. Avoid assuming that web-specific design patterns are appropriate for every application.
8. Preserve native interaction conventions when they improve usability.

Do not prescribe a particular framework, styling system, component library, rendering engine, or programming language.

Design principles are universal; implementation methods are platform-dependent.

## 11. Design Consistency and Evolution

A product's design must remain coherent as it grows.

Maintain consistency in:

- Color usage.
- Typography.
- Spacing.
- Component behavior.
- Interaction feedback.
- Terminology.
- Visual assets.
- Navigation patterns.

However, consistency does not mean every screen must look identical.

Different contexts may require different compositions while retaining the same underlying design language.

When improving an existing product:

- Preserve established patterns that work.
- Identify actual usability or visual problems.
- Avoid unnecessary redesigns.
- Introduce changes incrementally when appropriate.
- Maintain compatibility with existing functionality.
- Ensure new elements integrate naturally with the existing product.

## 12. Design Review Checklist

Before considering a design complete, review the following.

### Product Understanding

- [ ] Does the design reflect the actual product?
- [ ] Is the target audience considered?
- [ ] Are user needs and tasks understood?
- [ ] Is the visual direction appropriate?

### Visual Quality

- [ ] Is the visual hierarchy clear?
- [ ] Is the color system coherent?
- [ ] Is typography readable?
- [ ] Is the layout intentional?
- [ ] Are visual elements justified?
- [ ] Does the design avoid generic AI aesthetics?

### User Experience

- [ ] Are interactions predictable?
- [ ] Is navigation understandable?
- [ ] Are important states handled?
- [ ] Is feedback appropriate?
- [ ] Is accessibility considered?
- [ ] Is the experience appropriate for the target platform?

### Content

- [ ] Is the information accurate?
- [ ] Is the language natural?
- [ ] Are unnecessary descriptions removed?
- [ ] Are all claims verifiable?
- [ ] Are labels and terminology consistent?

### Implementation

- [ ] Does the implementation respect the existing technology stack?
- [ ] Are platform conventions followed?
- [ ] Is the design maintainable?
- [ ] Are unnecessary dependencies avoided?
- [ ] Does the implementation match the intended experience?

## 13. Agent Execution Rules

When receiving a design-related task:

1. Analyze the project and its context before making changes.
2. Identify the actual design or usability problem.
3. Inspect existing conventions and established design patterns.
4. Determine the appropriate design direction.
5. Consider the target platform and its limitations.
6. Make only changes that provide meaningful improvements.
7. Preserve existing functionality.
8. Avoid introducing unnecessary visual or technical complexity.
9. Validate the result in the relevant usage environments.
10. Review the final output against these standards.

Do not automatically redesign an entire product when the request only requires a specific improvement.

Do not claim that a design has been tested or validated unless actual verification has been performed.

If requirements are unclear, distinguish between reasonable design assumptions and decisions that require clarification.

## 14. Final Principle

Design is not about following a collection of fashionable visual patterns.

It is about understanding a problem, making deliberate decisions, and creating an experience that works naturally for its intended users.

A good digital product should feel coherent, functional, authentic, and thoughtfully crafted.

**Do not optimize for looking AI-generated or impressively complex. Optimize for being genuinely well-designed.**