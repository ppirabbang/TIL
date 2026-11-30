// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

// 부모 컨트랙트
contract Animal {
  function speak() public pure virtual returns (string memory) {
    return "...";
  }
}

// 자식 컨트랙트
contract Dog is Animal {
  function speak() public pure override returns (string memory) {
    // storage는 블록체인 저장소를 가리키는 포인터인데, 함수 밖으로 포인터를 내보내는 건 의미가 없어요. 호출자는 그 자리를 못 읽거든요. 그래서 반환할 때는 값을 복사해서 내보내요. 그 복사본이 놓이는 자리가 memory예요.
    return "Woof!";
  }
}

contract Parent {
  uint256 public value;

  function setValue(uint256 _value) public {
    value = _value;
  }
}

// Parent를 상속
contract Child is Parent {
  // Parent의 value, setValue를 그대로 사용 가능

  function doubleValue() public {
    value = value * 2; // 부모의 상태변수 접근
  }
}

contract A {
  function foo() public pure virtual returns (string memory) {
    //virtual은 "덮어써도 된다"는 허락이에요.
    return "A";
  }
}

contract B {
  function foo() public pure virtual returns (string memory) {
    return "B";
  }
}

contract C is A,B {
  // 둘 다 foo 가 있으므로 반드시 override 해야 됨
  function foo() public pure override(A,B) returns (string memory) {
    return "C";
  }
}

// // 상속 순서가 중요, 가장 기본적인 것 부터 가장 파생된 것 순서로
// contract D is A, B, C {
//   // A가 가장 기본, C가 가장 파생
//   // super 호출 시 순서 D -> C -> B -> A
// }

contract CParent {
  uint256 public x;

  constructor(uint256 _x) {
    x = _x;
  }
}

// 방법1 : 상속 선언 시 인자 전달
contract Child1 is CParent(10) {
  // x = 10으로 초기화
}

// 방법2 : constructor에서 인자 전달
contract Child2 is CParent {
  constructor(uint256 _x) CParent(_x) {
    // x = _x로 초기화
  }
}

// 다중 상속 시
contract MA {
  constructor(uint256 _a) {}
}

contract MB {
  constructor(uint256 _b) {}
}

contract MC is MA,MB {
  constructor(uint256 _a, uint256 _b) MA(_a) MB(_b) {}
}

contract SA {
  event Log(string message);

  function foo() public virtual {
    emit Log("A.foo");
  }
}

contract SB is SA {
  function foo() public virtual override {
    emit Log("B.foo");
    super.foo(); //A.foo() 호출
  }
}

contract SC is SA {
  function foo() public virtual override {
    emit Log("C.foo");
    super.foo(); // A.foo() 호출
  }
}

contract SD is SB, SC {
  function foo() public override(SB,SC) {
    emit Log("D.foo");
    super.foo(); // C.foo() -> B.foo() -> A.foo() 각각 한 번 씩만
  }
}

// 인터페이스는 함수 시그니처만 정의, 구현은 없음
// 인터페이스 정의
interface IERC20 {
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function approve(address spender, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
}

// 인터페이스 구현
abstract contract MyToken is IERC20 {
  mapping(address => uint256) private _balances;
  uint256 private _totalSupply;

  function totalSupply() external view override returns (uint256) {
    return _totalSupply;
  }

  function balanceOf(address account) external view override returns (uint256) {
      return _balances[account];
  }

}
// 인터페이스 규칙 : 상태 변수 불가, 구현 불가, 생성자 불가

// 다른 컨트랙스 호출 시 인터페이스 사용
contract TokenUser {
  IERC20 public token;

  constructor(address _token) {
    token = IERC20(_token);
    // 주소를 IERC20으로 다루겠다는 것, 새로 선언하는게 아님
  }

  function checkBalance(address user) public view returns (uint256) {
    return token.balanceOf(user);
  }

  function sendTokens(address to, uint256 amount) public {
    //token.transfer(to, amount);
  }
}

// abstract : 직접 배포 불가, 상속해서 사용
abstract contract AAnimal {
  string public name;

  constructor(string memory _name) {
    name = _name;
  }

  //구현된 함수
  function getName() public view returns (string memory) {
    return name;
  }

  // 구현 되지 않은 함수 (자식이 반드시 구현)
  function speak() public pure virtual returns (string memory);
}

contract ADog is AAnimal {
  constructor() AAnimal("Dog") {}

  //반드시 구현해야 함
  function speak() public pure override returns (string memory) {
    return "Woof!";
  }
}

contract ACat is AAnimal {
  constructor() AAnimal("Cat") {}

  function speak() public pure override returns (string memory) {
    return "Meow!";
  }
}

//Ownable
abstract contract Ownable {
  address private _owner;

  event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

  constructor() {
    _owner = msg.sender;
    emit OwnershipTransferred(address(0), _owner);
  }

  function owner() public view virtual returns (address) {
    return _owner;
  }

  modifier onlyOwner() {
    require(owner() == msg.sender, "Ownable: caller is not the onwer");
    _;
  }

  function transferOwnership(address newOwner) public virtual onlyOwner {
    require(newOwner != address(0), "Ownable: new owner is the zero address");
    emit OwnershipTransferred(_owner, newOwner);
    _owner = newOwner;
  }
}

//사용
contract MyContract is Ownable {
  function adminFunction() public onlyOwner {
    // owner 만 호출 가능
  }
}

//erc20 구현
abstract contract ERC20 is IERC20 {
  mapping(address => uint256) private _balances;
  mapping(address => mapping(address => uint256)) private _allowances;
  uint256 private _totalSupply;
  string private _name;
  string private _symbol;

  constructor(string memory name_ , string memory symbol_) {
    _name = name_;
    _symbol = symbol_;
  }

  function name() public view returns (string memory) {
    return _name;
  }

  function symbol() public view returns (string memory) {
    return _symbol;
  }

  function decimals() public pure returns (uint8) {
    return 18;
  }

  function totalSupply() public view returns (uint256) {
    return _totalSupply;
  }

  function balanceOf(address account) public view override returns (uint256) {
    return _balances[account];
  }

  function transfer(address to, uint256 amount) public override returns (bool) {
    _transfer(msg.sender, to, amount);
    return true;
  }

  function _transfer(address from, address to, uint256 amount) internal virtual {
    require(from != address(0), "ERC20: transfer from zero address");
    require(to != address(0), "ERC20: transfer to zero address");

    uint256 fromBalance = _balances[from];
    require(fromBalance >= amount, "ERC20: insufficient balance");

    _balances[from] = fromBalance - amount;
    _balances[to] += amount;

    emit Transfer(from, to, amount);
  }

  function _mint(address account, uint256 amount) internal virtual {
    require(account != address(0), "ERC20: mint to zero address");

    _totalSupply += amount;
    _balances[account] += amount;

    emit Transfer(address(0), account, amount);
  }
}

abstract contract MMyToken is ERC20, Ownable {
    constructor() ERC20("MyToken", "MTK") {
        _mint(msg.sender, 1000000 * 10**18);
    }

    function mint(address to, uint256 amount) public onlyOwner {
        _mint(to, amount);
    }
}
