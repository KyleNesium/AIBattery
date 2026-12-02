import Combine
import Foundation
import Testing
@testable import AIBatteryCore

/// A Claude sign-in at the per-provider cap, where a signed-out account makes room (3.6.0).
/// Which account a Claude sign-in is shows only after the first API call
/// (`resolveAccountIdentity`), so nothing is removed until then. Found in review: the
/// replacement took the first signed-out account even when the sign-in was back into
/// another, and that account's record and alias were gone.
///
/// Tokens are seeded in memory and every Keychain write goes to a sink, so nothing here
/// touches the Keychain.
@Suite("OAuthManager — sign-in at the cap", .serialized)
@MainActor
struct OAuthManagerSignInAtCapTests {
    private static let freshTokens = OAuthManager.TokenResult(
        accessToken: "at-new",
        refreshToken: "rt-new",
        expiresAt: Date().addingTimeInterval(3_600)
    )

    final class Box<Value>: @unchecked Sendable {
        var value: Value
        init(_ value: Value) {
            self.value = value
        }
    }

    private struct Accounts {
        let a = "org-a-\(UUID().uuidString)"
        let b = "org-b-\(UUID().uuidString)"
        let c = "org-c-\(UUID().uuidString)"
    }

    /// Three Claude accounts, each with the alias "alias <id>". The ids in `signedIn` hold a
    /// token; the rest are signed out, kept the way `expireSignIn` leaves them.
    private static func atTheCap(_ accounts: Accounts, signedIn: Set<String>) -> (manager: OAuthManager, cleanup: () -> Void) {
        UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.accounts)
        UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.activeAccountId)
        let manager = OAuthManager()
        manager.tokenPersistence = { _, _ in }
        manager.tokenCopy = { _, _ in true }
        for id in [accounts.a, accounts.b, accounts.c] {
            manager.accountStore.add(AccountRecord(id: id, displayName: "alias \(id)", addedAt: Date()))
            if signedIn.contains(id) {
                manager.seedTokensForTesting(accountId: id, accessToken: "at", refreshToken: "rt-\(id)", expiresAt: nil)
            }
        }
        return (manager, {
            UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.accounts)
            UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.activeAccountId)
        })
    }

    private static func pendingId(_ manager: OAuthManager) throws -> String {
        try #require(manager.accountStore.accounts.first(where: \.isPendingIdentity)?.id)
    }

    /// The review's case: A and B signed out, C signed in, and the sign-in is back into B.
    @Test func signingBackIntoAKeptAccountRemovesNoOther() throws {
        let ids = Accounts()
        let (manager, cleanup) = Self.atTheCap(ids, signedIn: [ids.c])
        defer { cleanup() }

        guard case .success = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("a signed-out account must make room at the cap"); return
        }
        #expect(manager.accountStore.accounts(for: .claude).count == 4, "nothing is removed before the identity is known")

        try manager.resolveAccountIdentity(tempId: Self.pendingId(manager), realOrgId: ids.b)

        #expect(manager.accountStore.accounts.map(\.id) == [ids.a, ids.b, ids.c])
        #expect(manager.accountStore.account(id: ids.a)?.displayName == "alias \(ids.a)", "the other signed-out account stays")
        #expect(manager.accountStore.account(id: ids.b)?.displayName == "alias \(ids.b)", "the account signed back into keeps its alias")
        #expect(manager.isAuthenticated(accountId: ids.b))
        #expect(!manager.isAuthenticated(accountId: ids.a))
    }

    /// Found in the re-check: B's card still says "signed out" while the first sign-in back
    /// into B waits for its identity, so the user can sign into B a second time. The second
    /// resolving first must not make room for the first, which merges into B as well.
    @Test func twoSignInsBackIntoOneKeptAccountRemoveNoOther() throws {
        let ids = Accounts()
        let (manager, cleanup) = Self.atTheCap(ids, signedIn: [ids.c])
        defer { cleanup() }

        guard case .success = manager.registerClaudeSignIn(Self.freshTokens),
              case .success = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("each signed-out account makes room for one sign-in"); return
        }
        let waiting = manager.accountStore.accounts.filter(\.isPendingIdentity).map(\.id)
        try #require(waiting.count == 2)

        manager.resolveAccountIdentity(tempId: waiting[1], realOrgId: ids.b)
        #expect(manager.accountStore.account(id: ids.a) != nil, "the first sign-in, still waiting, may need no room")
        manager.resolveAccountIdentity(tempId: waiting[0], realOrgId: ids.b)

        #expect(manager.accountStore.accounts.map(\.id) == [ids.a, ids.b, ids.c])
        #expect(manager.accountStore.account(id: ids.a)?.displayName == "alias \(ids.a)")
    }

    /// A sign-in that turns out to be a new account takes the signed-out account's place,
    /// once its identity is known.
    @Test func aNewAccountReplacesASignedOutOneOnceItsIdentityIsKnown() throws {
        let ids = Accounts()
        let (manager, cleanup) = Self.atTheCap(ids, signedIn: [ids.b, ids.c])
        defer { cleanup() }
        let newId = "org-new-\(UUID().uuidString)"

        guard case .success = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("a signed-out account must make room at the cap"); return
        }
        try manager.resolveAccountIdentity(tempId: Self.pendingId(manager), realOrgId: newId)

        #expect(manager.accountStore.accounts.map(\.id) == [ids.b, ids.c, newId])
        #expect(manager.isAuthenticated(accountId: newId))
        #expect(manager.accountStore.activeAccountId == newId)
    }

    /// A sign-in waiting one over the cap has taken the signed-out account's room, so a
    /// second one cannot stack on top and leave four accounts once both resolve.
    @Test func aSignInWaitingOverTheCapHoldsTheRoom() {
        let ids = Accounts()
        let (manager, cleanup) = Self.atTheCap(ids, signedIn: [ids.b, ids.c])
        defer { cleanup() }
        #expect(manager.hasRoomForSignIn(provider: .claude))

        guard case .success = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("a signed-out account must make room at the cap"); return
        }
        #expect(!manager.hasRoomForSignIn(provider: .claude))

        let persisted = Box<[String]>([])
        manager.tokenPersistence = { _, storageKey in persisted.value.append(storageKey) }
        guard case .failure(.maxAccountsReached) = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("a second sign-in must be refused while the first holds the room"); return
        }
        #expect(persisted.value.isEmpty, "a refused sign-in must write no token")
        #expect(manager.accountStore.accounts(for: .claude).count == 4)
    }

    /// The add-account overlay closes on `signInCompleted`. It used to wait for the account
    /// count to grow, which a sign-in back into a kept account never does.
    @Test func aClaudeSignInIsAnnouncedAndARefusalIsNot() throws {
        let ids = Accounts()
        let (manager, cleanup) = Self.atTheCap(ids, signedIn: [ids.a, ids.b, ids.c])
        defer { cleanup() }
        let announced = Box<[String]>([])
        let watching = manager.signInCompleted.sink { announced.value.append($0) }
        defer { watching.cancel() }

        guard case .failure(.maxAccountsReached) = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("three signed-in accounts leave no room"); return
        }
        #expect(announced.value.isEmpty)

        manager.seedTokensForTesting(accountId: ids.a, accessToken: nil, refreshToken: nil, expiresAt: nil)
        guard case .success = manager.registerClaudeSignIn(Self.freshTokens) else {
            Issue.record("a signed-out account must make room at the cap"); return
        }
        #expect(try announced.value == [Self.pendingId(manager)])
    }
}
