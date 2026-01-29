# Contributing to Moltbot Proxy Patch

Thank you for your interest in contributing! This document provides guidelines for contributing to this project.

## How to Contribute

### Reporting Issues

If you encounter a problem:

1. Check if the issue already exists in the [Issues](https://github.com/ashleytechhk/moltbolt_proxy/issues) section
2. If not, create a new issue with:
   - Clear title describing the problem
   - Your operating system (macOS/Linux/Windows)
   - Moltbot/Clawdbot version
   - Steps to reproduce
   - Expected vs actual behavior
   - Relevant log output

### Suggesting Enhancements

For feature requests:

1. Check existing issues to avoid duplicates
2. Create a new issue with the label "enhancement"
3. Describe:
   - The problem you're trying to solve
   - Your proposed solution
   - Why this would be useful to others

### Pull Requests

1. **Fork the repository**
   ```bash
   git clone https://github.com/ashleytechhk/moltbolt_proxy.git
   cd moltbot_proxy
   ```

2. **Create a feature branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

3. **Make your changes**
   - Keep changes focused and atomic
   - Test on your platform (and others if possible)
   - Update documentation if needed

4. **Test your changes**
   - Test the install script on a fresh installation
   - Verify the patch works correctly
   - Test uninstall/restore functionality

5. **Commit your changes**
   ```bash
   git add .
   git commit -m "Brief description of changes"
   ```

   Use clear commit messages:
   - `feat: Add support for SOCKS5 proxies`
   - `fix: Handle spaces in npm prefix path`
   - `docs: Update Windows installation instructions`

6. **Push to your fork**
   ```bash
   git push origin feature/your-feature-name
   ```

7. **Open a Pull Request**
   - Go to the original repository
   - Click "New Pull Request"
   - Select your branch
   - Provide a clear description of your changes

## Development Guidelines

### Code Style

- **Shell scripts**: Use shellcheck for linting
- **PowerShell**: Follow PowerShell best practices
- **Documentation**: Use clear, concise language
- **Comments**: Add comments for complex logic

### Testing

Before submitting a PR, test on:

- **macOS**: Both Intel and Apple Silicon if possible
- **Linux**: At least one major distribution (Ubuntu/Debian/CentOS)
- **Windows**: Windows 10 or 11

Test scenarios:
1. Fresh installation
2. Patching an already-patched installation
3. Uninstall/restore
4. Invalid proxy URLs
5. Missing npm packages

### Documentation

- Update README.md if adding features
- Add examples for new use cases
- Keep language simple and accessible
- Test all commands in documentation

## Areas for Contribution

Here are some areas where contributions would be particularly valuable:

### High Priority

- [ ] Automated testing script
- [ ] Support for SOCKS5 proxies
- [ ] npm post-install hook template
- [ ] Video tutorial/demo
- [ ] Translations (Chinese, Japanese, German, French, Spanish)

### Medium Priority

- [ ] GUI installer (Electron or native)
- [ ] Configuration file support
- [ ] Multiple proxy profiles
- [ ] Proxy auto-detection
- [ ] Integration with system proxy settings

### Documentation

- [ ] More detailed troubleshooting guide
- [ ] Corporate firewall setup guide
- [ ] mitmproxy debugging tutorial
- [ ] Common proxy server configurations

### Platform-Specific

- [ ] Docker container support
- [ ] Homebrew formula
- [ ] Windows Package Manager (winget) support
- [ ] APT/YUM repository
- [ ] NixOS package

## Questions?

If you have questions about contributing:

1. Check the [README.md](README.md)
2. Search existing issues
3. Create a new issue with the "question" label

## Code of Conduct

### Our Standards

- Be respectful and inclusive
- Welcome newcomers
- Focus on constructive feedback
- Assume good intentions

### Unacceptable Behavior

- Harassment or discrimination
- Trolling or insulting comments
- Publishing others' private information
- Other unprofessional conduct

## License

By contributing, you agree that your contributions will be licensed under the MIT License.

## Thank You!

Your contributions make this project better for everyone. Thank you for taking the time to contribute!
