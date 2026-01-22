# Contributing to Google Drive Smart Sync Ansible

Thank you for your interest in contributing! This document provides guidelines
for contributing to this project.

## Code of Conduct

Please be respectful and constructive in all interactions.

## How to Contribute

### Reporting Issues

1. Check existing issues first to avoid duplicates
2. Use the issue templates if available
3. Include:
   - Your OS and version
   - Ansible version (`ansible --version`)
   - rclone version (`rclone version`)
   - Steps to reproduce
   - Expected vs actual behavior
   - Relevant log output

### Suggesting Features

1. Open an issue with the "feature request" label
2. Describe the use case
3. Explain why existing features don't meet the need

### Submitting Code

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/my-feature`)
3. Make your changes
4. Test your changes locally
5. Commit with clear messages
6. Push to your fork
7. Open a Pull Request

## Development Setup

```bash
# Clone your fork
git clone https://github.com/YOUR_USERNAME/gdrive-mount-ansible.git
cd gdrive-mount-ansible

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install dependencies
pip install -r requirements.txt
pip install ansible-lint yamllint

# Run syntax checks
ansible-playbook --syntax-check main.yml

# Run linting
ansible-lint main.yml
yamllint .
```

## Code Standards

### Ansible

- Use YAML syntax (not JSON)
- Use `name:` for all tasks
- Use meaningful task names that describe the action
- Follow [Ansible Best Practices](https://docs.ansible.com/ansible/latest/user_guide/playbooks_best_practices.html)
- Use `become: true` only when necessary
- Prefer modules over shell/command when possible

### Documentation

- Update README.md for user-facing changes
- Update ARCHITECTURE.md for structural changes
- Add inline comments for complex logic
- Keep documentation current with code

### Testing

Before submitting:

```bash
# Syntax check all playbooks
ansible-playbook --syntax-check main.yml
ansible-playbook --syntax-check playbooks/*.yml

# Run linting
ansible-lint main.yml playbooks/*.yml

# Test defaults
ansible-playbook tests/test-defaults.yml
```

## Commit Messages

Use clear, descriptive commit messages:

```
feat: Add support for Alpine Linux
fix: Correct FUSE detection on Fedora
docs: Update installation instructions
refactor: Simplify OAuth token handling
test: Add syntax check for new playbooks
```

Prefixes:
- `feat:` - New feature
- `fix:` - Bug fix
- `docs:` - Documentation only
- `refactor:` - Code change that doesn't fix bug or add feature
- `test:` - Adding or updating tests
- `chore:` - Maintenance tasks

## Pull Request Process

1. Update documentation for any user-facing changes
2. Ensure all tests pass
3. Request review from maintainers
4. Address review feedback
5. Squash commits if requested

## Security

- Never commit secrets, tokens, or credentials
- Use Ansible Vault for sensitive data in examples
- Report security issues privately (see SECURITY.md)

## Questions?

Open an issue with the "question" label or start a discussion.

## License

By contributing, you agree that your contributions will be licensed under
the MIT License.
