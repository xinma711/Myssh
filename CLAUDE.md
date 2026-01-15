# CLAUDE.md - AI Assistant Guide for Myssh

> **Project Status**: New Repository - Initial Setup Phase
>
> This document provides comprehensive guidance for AI assistants working on the Myssh project. It will be updated as the codebase evolves.

## Table of Contents
- [Repository Overview](#repository-overview)
- [Codebase Structure](#codebase-structure)
- [Development Workflows](#development-workflows)
- [Key Conventions](#key-conventions)
- [AI Assistant Guidelines](#ai-assistant-guidelines)
- [Common Tasks](#common-tasks)

---

## Repository Overview

### Project Information
- **Name**: Myssh
- **Repository**: xinma711/Myssh
- **Purpose**: [To be documented as project develops]
- **Type**: [Application type to be determined - likely SSH-related tool based on name]

### Current State
This is a newly initialized repository. This document will be updated as:
- Source code is added
- Build systems are configured
- Development workflows are established
- Testing frameworks are integrated

---

## Codebase Structure

### Expected Directory Layout
```
Myssh/
├── src/              # Source code (to be created)
├── tests/            # Test files (to be created)
├── docs/             # Documentation (to be created)
├── config/           # Configuration files (to be created)
├── .github/          # GitHub workflows and configurations
├── CLAUDE.md         # This file - AI assistant guide
├── README.md         # Project documentation (to be created)
└── [build configs]   # Package.json, Makefile, etc. (to be created)
```

### Key Files (To Be Added)
- **Entry Points**: [Main application entry point - location TBD]
- **Configuration**: [Config file locations - TBD]
- **Tests**: [Test suite location and runner - TBD]
- **Build**: [Build configuration - TBD]

---

## Development Workflows

### Branch Strategy
- **Development Branch**: Always work on branches prefixed with `claude/`
- **Branch Format**: `claude/<description>-<sessionId>`
- **Main Branch**: [To be determined when established]

### Git Workflow
1. **Create/Switch to Feature Branch**:
   ```bash
   git checkout -b claude/feature-name-<sessionId>
   ```

2. **Making Commits**:
   ```bash
   git add <files>
   git commit -m "Clear, descriptive commit message"
   ```

3. **Pushing Changes**:
   ```bash
   git push -u origin claude/<branch-name>
   ```
   - CRITICAL: Branch must start with 'claude/' and end with matching session ID
   - Retry up to 4 times with exponential backoff (2s, 4s, 8s, 16s) on network errors

4. **Creating Pull Requests**:
   ```bash
   gh pr create --title "PR Title" --body "Description"
   ```

### Build Process
[To be documented when build system is configured]

### Testing Strategy
[To be documented when testing framework is added]

**Before Committing:**
- [ ] Run tests (when available)
- [ ] Run linter (when configured)
- [ ] Verify build succeeds (when applicable)
- [ ] Review changes for security vulnerabilities

---

## Key Conventions

### Code Style
[To be documented based on language and tooling choices]

**General Principles:**
- Write clear, self-documenting code
- Follow established patterns in the codebase
- Keep functions focused and single-purpose
- Use meaningful variable and function names

### Naming Conventions
[To be established as codebase develops]

### Error Handling
[To be documented based on implementation language]

### Security Guidelines
- Never commit secrets or credentials
- Validate all external input
- Follow OWASP top 10 best practices
- Be cautious with:
  - Command injection vulnerabilities
  - SQL injection (if database is used)
  - XSS vulnerabilities (if web interface is added)
  - Path traversal issues

---

## AI Assistant Guidelines

### Before Making Changes

1. **Always Read First**: Never propose changes to code you haven't read
2. **Understand Context**: Review related files and dependencies
3. **Check Existing Patterns**: Follow established conventions in the codebase
4. **Plan Complex Tasks**: Use TodoWrite tool for multi-step operations

### Making Changes

1. **Avoid Over-Engineering**:
   - Only make requested changes
   - Don't add unrequested features
   - Don't refactor unrelated code
   - Keep solutions simple and focused

2. **Security First**:
   - Check for common vulnerabilities
   - Validate inputs at system boundaries
   - Don't add unnecessary error handling for internal code
   - Fix security issues immediately if discovered

3. **Tool Usage**:
   - Use Read tool for examining files
   - Use Edit tool for modifying existing files
   - Use Write tool only for new files
   - Use Task tool for complex exploration
   - Use Bash for git operations and system commands

### Code Review Checklist

Before marking any task complete:
- [ ] Code follows project conventions
- [ ] No security vulnerabilities introduced
- [ ] Changes are minimal and focused
- [ ] No debugging code or comments left behind
- [ ] Git history is clean with descriptive commits

### Communication Style

- Be concise and technical
- Focus on facts over validation
- No unnecessary emojis (unless requested)
- No superlatives or excessive praise
- Provide objective guidance

---

## Common Tasks

### Adding a New Feature

1. Read relevant existing code
2. Plan implementation (use TodoWrite for complex features)
3. Implement following existing patterns
4. Test the changes
5. Commit with clear message
6. Push to feature branch

### Fixing a Bug

1. Understand the bug by reading affected code
2. Identify root cause
3. Implement minimal fix (don't refactor surrounding code)
4. Verify fix works
5. Commit and push

### Refactoring

1. Only refactor when explicitly requested
2. Understand the code thoroughly first
3. Make changes incrementally
4. Ensure tests pass after each change
5. Keep changes focused on the refactoring goal

### Documentation

- Update this CLAUDE.md as the project evolves
- Don't create documentation files unless requested
- Keep README.md up to date with significant changes
- Document complex algorithms inline (sparingly)

---

## File References

When discussing code, use this format for references:
```
file_path:line_number
```

Example: `src/main.js:142` for line 142 in src/main.js

---

## Updates and Maintenance

**Last Updated**: 2026-01-15

### Changelog
- 2026-01-15: Initial CLAUDE.md created for new repository

### When to Update This Document

Update this file when:
- Project structure changes significantly
- New development workflows are established
- Build or test processes are configured
- New conventions are adopted
- Language/framework is chosen and configured

---

## Notes for Current State

Since this is a new repository with no code yet, AI assistants should:

1. **Ask clarifying questions** about:
   - Programming language to use
   - Project architecture preferences
   - Build system preferences
   - Testing framework choices

2. **Establish foundations** properly:
   - Follow best practices for chosen language
   - Set up proper project structure from the start
   - Configure appropriate tooling
   - Add necessary configuration files

3. **Update this document** as decisions are made and code is added

4. **Focus on**:
   - Clean, maintainable code from the start
   - Proper security practices
   - Clear project organization
   - Good documentation habits

---

## Additional Resources

[To be added as project develops]

- Project Wiki: [TBD]
- API Documentation: [TBD]
- Architecture Diagrams: [TBD]
- Contributing Guide: [TBD]

---

**Remember**: This is a living document. Keep it updated as the project evolves to help future AI assistants (and developers) work effectively with the codebase.
