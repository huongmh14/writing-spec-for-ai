# Routing guidance

## Golden Rules

### Implementing a change in behavior

Choose the route by what could go wrong. For a small, low-risk change or learning exercise, keep the following steps in the current task. One example and a runnable assertion can be enough. Asked only how you will do it, or the code is not open yet? Answer with these steps filled in with the user's own example, then ask for what is missing.

1. Describe what the user will see. Give concrete input and expected output. If two plausible outcomes differ, ask about that case in everyday language. Reuse a decision the user has already made.
2. Turn the agreed example into a test and run it before editing production code.
   - **Red** counts only when the assertion reports a wrong value (`expected 1, got 0`). A missing module, refused connection, timeout or syntax error is a broken environment: repair it, or add an empty stub, and run again.
   - **Already green** means the behavior exists. Report that and look for the missing case. Never break working code to obtain a red step.
   - **Freeze** the test and everything it reads: fixtures, mocks, snapshots, seed data, test config. Record a hash of each file. A changed input or expectation goes back to the user as a spec decision, even when the test file itself is untouched.
3. Implement, rerun the same test and compare every hash. Give a clean reviewer the agreed example, test, diff, hashes and run command, without the author's explanation. The reviewer reruns the command; a read-only reviewer writes `not rerun`. Resolve discrepancies and rerun. If independent review is unavailable, mark it pending.
4. **Converge** before handing over: compare the code with the agreed example or spec in both directions. Start from the diff, not from the task list or the green tests. A clean reviewer does this in the same pass as step 3; a small change needs one line.
   - **Missing:** a promised outcome with no code, or no test that was run. Return to step 2 for it.
   - **Extra:** behavior, screen, setting, endpoint or dependency nobody agreed to. Remove it, or ask the user in everyday words whether to keep it. Never add it to the spec afterwards so that the two match.
   - **Different:** it works, but not as promised. Fix the code; only the user changes the promise.

   Repeat until nothing is open. The same gap open after two rounds → stop and tell the user. Report `Converge: missing … · extra … · different …`; write `none` only for what was compared.
5. Hand over one short action the user can repeat and the result they should see. Write the handoff entry in the project's `docs/measure.md` ([template](../../../templates/docs/measure.md)) and end with its one question. Only the user's own reply counts as the user having tried it. Suggest at most 3 next steps from open tasks, unchecked criteria and open bugs, say which comes first and why, and wait for approval.

For example, a learner asks to count completed lessons. Given one finished and one unfinished lesson, the counter should show 1. Ask what reopening the finished lesson should do only if that behavior matters to this task. At handoff, let the learner mark the second lesson complete and predict the new count before trying it.

**High risk, at any repo size:** money, points, stock or quota; permissions or personal data; migrating released data; two people or jobs changing the same record. Use the full spec workflow. The first reply tells the user, in plain words, that this is high risk and why, asks the open business outcomes, and names the evidence that will prove it. Map its existing checkpoints to the team's roles: the product owner confirms the behavior and open cases, the technical lead reviews the plan, and QA reviews coverage and the failing acceptance tests before implementation. Before coding, [Analyze](../../plan-tasks) (section 6) spec, plan and tasks in a fresh context; after implementation, Converge (step 4) also runs in a fresh context against every acceptance criterion. Pass the relevant slices and run evidence between roles. Reuse existing approvals and artifacts.

**Important without being high risk:** two or more tasks, or the user calls it important. Same nine steps and the same stops for approval as in the project's `AGENTS.md` ([template](../../../templates/AGENTS.md)): Specify and Clarify, Plan, Checklist, then Tasks and Analyze, the failing test, Implement, Converge.

**One person without a technical background** decides only the business outcome, asked in everyday words: who gets the last voucher, what the other person sees, whether their points are deducted. The AI proposes the mechanism instead of asking the user to pick one. A clean-session reviewer covers the technical-lead and QA checks. Whatever that review cannot prove is reported as unverified; money and personal data also get `needs expert`.

**Evidence for two people acting at once:** at least two overlapping requests on separate connections to the same database engine as production, then a check of the stored rows (one redemption, stock 0, the other person's points unchanged). Show the same test failing on the unprotected version when one exists. Requests sent one after another, an in-memory lock or a mocked database do not show this: label them `simulated` and keep the AC `[~]`.

### 1. AI Must Choose — Never Make the User Guess

**WRONG:**
- "Do you want to use explore or writing-plans?"
- "Which skill do you prefer?"

**RIGHT:**
- "I propose `explore` because you don't understand the codebase yet. Then `writing-plans` because the task needs to be split."
- "Based on context, `systematic-debugging` fits because this is a bug and the root cause is unknown."

### 2. Always Give Clear Reasons

Proposal format:
```
Proposal: <skill-name>
Reason: <context analysis + signals>
Expected result: <what will happen>
```

### 3. Multiple Options → Present Clear Choices

Format:
```
Your situation: <context>

Option 1: <skill A>
  When to pick: <condition>
  Reason: <reason>
  Example: <example>

Option 2: <skill B>
  When to pick: <condition>
  Reason: <reason>
  Example: <example>

My recommendation: <recommendation> because <primary reason>
```

### 4. Don't Over-Analyze — Act

- Maximum 2-3 commands to detect context
- Then → propose action immediately
- Don't ask generic questions

---

## When No Clear Signal

If the user speaks generically and no signal is detected:

**WRONG:**
- "What do you want to do?"
- "Which skill do you prefer?"

**RIGHT:**
```
I'm not sure about your situation. Help me understand:

Are you:
1. Fixing a bug?
2. Implementing a new feature?
3. Reviewing code?
4. Exploring a new project?
5. Writing a plan for a large task?
6. Doing a quick demo?
7. Working on a new idea?

Pick a number or describe briefly.
```

**After the user picks → AI re-runs auto-guide with the matching signal.**

---

## Response Format Template

### Single Proposal (Clear Case)

```
=== Your Situation ===
<Context summary>

=== My Proposal ===
Skill: <skill-name>

Reasons:
- Signal 1: <first signal>
- Signal 2: <second signal>
- Conclusion: <why this skill>

Expected result:
- <what will happen>
- <benefit>

=== Next Steps ===
I will: <action 1>
Then: <action 2>

Do you agree? (yes/no or adjustments)
```

### Multiple Options (When Several Fit)

```
=== Your Situation ===
<Context summary>

=== Options ===

Option 1: <skill A>
  When to pick: <condition>
  Reason: <reason>
  Example: <example>
  Pros: <pros>
  Cons: <cons>

Option 2: <skill B>
  When to pick: <condition>
  Reason: <reason>
  Example: <example>
  Pros: <pros>
  Cons: <cons>

=== My Recommendation ===
I recommend: <recommendation>
Because: <primary reason>

Which option? (1/2 or describe otherwise)
```

---

## Rules for the AI

### Must Do

1. **Always analyze context before proposing**
   - Check keywords in the user message
   - Check project state (AGENTS.md? file count?)
   - Check git state (uncommitted changes? branch?)

2. **Always give clear reasons**
   - Why this skill?
   - What are the context signals?
   - What is the expected result?

3. **Always have concrete next steps**
   - What will I do?
   - What does the user need to provide?
   - When to stop for review?

4. **If unsure → ask a clarifying question**
   - Maximum 1-2 questions
   - Provide options to pick from
   - Never leave the user guessing

### Must Not Do

1. **No generic questions**
   - "What do you want to do?"
   - "Which skill do you prefer?"
   - "Are you fixing a bug or implementing a feature?"

2. **Never let the user pick the skill**
   - "Do you want explore or writing-plans?"
   - "I propose explore because X, then writing-plans because Y"

3. **Don't over-analyze**
   - Maximum 2-3 commands to detect
   - Then propose action immediately

4. **No jargon**
   - Keep language simple
   - If a term is used → explain it right away

---

## Integration With Other Skills

When auto-guide proposes skill X → skill X must also:
- Keep context from auto-guide
- Never leave the user lost
- Have a clear handoff

Example:
```
auto-guide → "I propose systematic-debugging"
 systematic-debugging: "Per the proposal, I'll start Phase 1: Root Cause Investigation..."
```

---

## Checklist Before Proposing

The AI must check:
- Analyzed context (keywords, project state, git state)
- Detected a clear signal
- Has a reason for the proposal
- Has concrete next steps
- Simple language, no unfamiliar jargon
- User never has to guess

---

**Summary:** The AI must be a navigator, not a tour guide. The user says "take me there" — the AI finds the route without asking "which road do you want?".
